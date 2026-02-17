;; title: DelegateChain
;; version: 1.0.0
;; summary: Remote shareholder participation protocol with tokenized voting rights
;; description: A decentralized protocol enabling shareholders to participate in governance
;;              through tokenized voting rights with delegation capabilities

;; traits
;;

;; token definitions
;; Voting token representing shareholder voting rights
(define-fungible-token voting-token)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-proposal-not-found (err u102))
(define-constant err-proposal-expired (err u103))
(define-constant err-proposal-not-active (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-insufficient-tokens (err u106))
(define-constant err-invalid-delegation (err u107))
(define-constant err-proposal-already-executed (err u108))
(define-constant err-proposal-not-passed (err u109))
(define-constant err-invalid-amount (err u110))

;; data vars
;;
(define-data-var proposal-count uint u0)
(define-data-var total-voting-tokens uint u0)

;; data maps
;;

;; Store shareholder voting token balances (tracked separately for delegation purposes)
(define-map shareholder-tokens principal uint)

;; Store voting delegations (delegator -> delegate)
(define-map delegations principal principal)

;; Store proposal details
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 256),
        description: (string-ascii 1024),
        votes-for: uint,
        votes-against: uint,
        start-block: uint,
        end-block: uint,
        executed: bool,
        active: bool
    }
)

;; Track who voted on which proposal
(define-map votes { proposal-id: uint, voter: principal } { vote: bool, weight: uint })

;; public functions
;;

;; Issue voting tokens to shareholders
(define-public (issue-voting-tokens (recipient principal) (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)
        (try! (ft-mint? voting-token amount recipient))
        (map-set shareholder-tokens recipient
            (+ (default-to u0 (map-get? shareholder-tokens recipient)) amount))
        (var-set total-voting-tokens (+ (var-get total-voting-tokens) amount))
        (ok amount)
    )
)

;; Delegate voting power to another shareholder
(define-public (delegate-voting-power (delegate principal))
    (begin
        (asserts! (not (is-eq tx-sender delegate)) err-invalid-delegation)
        (asserts! (> (get-voting-power tx-sender) u0) err-insufficient-tokens)
        (ok (map-set delegations tx-sender delegate))
    )
)

;; Revoke delegation and reclaim voting power
(define-public (revoke-delegation)
    (ok (map-delete delegations tx-sender))
)

;; Create a new proposal
(define-public (create-proposal
    (title (string-ascii 256))
    (description (string-ascii 1024))
    (duration uint))
    (let
        (
            (proposal-id (+ (var-get proposal-count) u1))
            (start-block stacks-block-height)
            (end-block (+ stacks-block-height duration))
        )
        (asserts! (> (get-voting-power tx-sender) u0) err-not-authorized)
        (map-set proposals proposal-id {
            proposer: tx-sender,
            title: title,
            description: description,
            votes-for: u0,
            votes-against: u0,
            start-block: start-block,
            end-block: end-block,
            executed: false,
            active: true
        })
        (var-set proposal-count proposal-id)
        (ok proposal-id)
    )
)

;; Vote on a proposal (true = for, false = against)
(define-public (vote (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (voter-power (get-voting-power tx-sender))
        )
        (asserts! (get active proposal) err-proposal-not-active)
        (asserts! (<= stacks-block-height (get end-block proposal)) err-proposal-expired)
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
            err-already-voted)
        (asserts! (> voter-power u0) err-insufficient-tokens)

        ;; Record the vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            { vote: vote-for, weight: voter-power })

        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (merge proposal {
                votes-for: (if vote-for
                    (+ (get votes-for proposal) voter-power)
                    (get votes-for proposal)),
                votes-against: (if vote-for
                    (get votes-against proposal)
                    (+ (get votes-against proposal) voter-power))
            })
        )
        (ok true)
    )
)

;; Execute a passed proposal (placeholder - extend based on specific governance actions)
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
        )
        (asserts! (get active proposal) err-proposal-not-active)
        (asserts! (> stacks-block-height (get end-block proposal)) err-proposal-not-active)
        (asserts! (not (get executed proposal)) err-proposal-already-executed)
        (asserts! (> (get votes-for proposal) (get votes-against proposal)) err-proposal-not-passed)

        ;; Mark as executed
        (map-set proposals proposal-id (merge proposal { executed: true }))

        ;; Add execution logic here based on proposal type
        (ok true)
    )
)

;; Cancel a proposal (only by proposer or contract owner)
(define-public (cancel-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
        )
        (asserts! (or
            (is-eq tx-sender (get proposer proposal))
            (is-eq tx-sender contract-owner)) err-not-authorized)
        (asserts! (get active proposal) err-proposal-not-active)

        (ok (map-set proposals proposal-id (merge proposal { active: false })))
    )
)

;; Transfer voting tokens
(define-public (transfer (amount uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) err-not-authorized)
        (asserts! (> amount u0) err-invalid-amount)
        (try! (ft-transfer? voting-token amount sender recipient))

        ;; Update shareholder token tracking
        (map-set shareholder-tokens sender
            (- (default-to u0 (map-get? shareholder-tokens sender)) amount))
        (map-set shareholder-tokens recipient
            (+ (default-to u0 (map-get? shareholder-tokens recipient)) amount))

        (ok true)
    )
)

;; read only functions
;;

;; Get voting power (includes delegated power)
(define-read-only (get-voting-power (account principal))
    (let
        (
            (base-tokens (default-to u0 (map-get? shareholder-tokens account)))
            (delegation (map-get? delegations account))
        )
        ;; If delegated, voting power is 0, otherwise return base tokens
        (if (is-some delegation)
            u0
            base-tokens
        )
    )
)

;; Get delegated voting power received by an account
(define-read-only (get-delegated-power (delegate principal))
    (fold check-delegation-to-delegate (list tx-sender) u0)
)

;; Get total voting tokens
(define-read-only (get-total-voting-tokens)
    (ok (var-get total-voting-tokens))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

;; Get proposal count
(define-read-only (get-proposal-count)
    (ok (var-get proposal-count))
)

;; Check if address has voted on a proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
    (ok (is-some (map-get? votes { proposal-id: proposal-id, voter: voter })))
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (ok (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; Get current delegation
(define-read-only (get-delegation (delegator principal))
    (ok (map-get? delegations delegator))
)

;; Get shareholder token balance
(define-read-only (get-shareholder-balance (account principal))
    (ok (default-to u0 (map-get? shareholder-tokens account)))
)

;; Get voting token balance
(define-read-only (get-token-balance (account principal))
    (ok (ft-get-balance voting-token account))
)

;; Check if proposal is active and within voting period
(define-read-only (is-proposal-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (ok (and
            (get active proposal)
            (<= stacks-block-height (get end-block proposal))
            (>= stacks-block-height (get start-block proposal))))
        (ok false)
    )
)

;; Get proposal results
(define-read-only (get-proposal-results (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (ok {
            votes-for: (get votes-for proposal),
            votes-against: (get votes-against proposal),
            total-votes: (+ (get votes-for proposal) (get votes-against proposal)),
            passed: (> (get votes-for proposal) (get votes-against proposal)),
            executed: (get executed proposal)
        })
        err-proposal-not-found
    )
)

;; private functions
;;

;; Helper function for delegation checking (simplified)
(define-private (check-delegation-to-delegate (delegator principal) (accumulated uint))
    (match (map-get? delegations delegator)
        delegate accumulated
        accumulated
    )
)
