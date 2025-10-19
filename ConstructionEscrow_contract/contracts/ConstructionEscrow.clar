;; title: ConstructionEscrow
;; version: 1.0.0
;; summary: Multi-signature wallet smart contract for construction projects
;; description: A construction escrow contract requiring approval from contractor, client, and architect
;;              for milestone-based payments and fund releases

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-already-initialized (err u102))
(define-constant err-not-initialized (err u103))
(define-constant err-milestone-not-found (err u104))
(define-constant err-milestone-already-approved (err u105))
(define-constant err-milestone-already-paid (err u106))
(define-constant err-insufficient-funds (err u107))
(define-constant err-invalid-amount (err u108))
(define-constant err-already-approved (err u109))
(define-constant err-not-all-approved (err u110))

;; data vars
(define-data-var project-initialized bool false)
(define-data-var contractor principal tx-sender)
(define-data-var client principal tx-sender)
(define-data-var architect principal tx-sender)
(define-data-var total-escrow-amount uint u0)
(define-data-var milestone-nonce uint u0)

;; data maps
(define-map milestones
    uint
    {
        description: (string-ascii 256),
        amount: uint,
        contractor-approved: bool,
        client-approved: bool,
        architect-approved: bool,
        paid: bool,
        created-at: uint
    }
)

(define-map project-balance principal uint)

;; private functions
(define-private (is-contractor (sender principal))
    (is-eq sender (var-get contractor))
)

(define-private (is-client (sender principal))
    (is-eq sender (var-get client))
)

(define-private (is-architect (sender principal))
    (is-eq sender (var-get architect))
)

(define-private (is-authorized (sender principal))
    (or (is-contractor sender)
        (or (is-client sender)
            (is-architect sender)))
)

(define-private (all-approved (milestone-id uint))
    (match (map-get? milestones milestone-id)
        milestone (and (get contractor-approved milestone)
                      (and (get client-approved milestone)
                           (get architect-approved milestone)))
        false
    )
)

;; read only functions
(define-read-only (get-project-info)
    {
        initialized: (var-get project-initialized),
        contractor: (var-get contractor),
        client: (var-get client),
        architect: (var-get architect),
        total-escrow: (var-get total-escrow-amount)
    }
)

(define-read-only (get-milestone (milestone-id uint))
    (map-get? milestones milestone-id)
)

(define-read-only (get-contract-balance)
    (stx-get-balance (as-contract tx-sender))
)

(define-read-only (get-milestone-count)
    (var-get milestone-nonce)
)

(define-read-only (is-milestone-approved (milestone-id uint))
    (all-approved milestone-id)
)

;; public functions

;; Initialize the project with contractor, client, and architect
(define-public (initialize-project (contractor-address principal)
                                   (client-address principal)
                                   (architect-address principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (var-get project-initialized)) err-already-initialized)
        (var-set contractor contractor-address)
        (var-set client client-address)
        (var-set architect architect-address)
        (var-set project-initialized true)
        (ok true)
    )
)

;; Client deposits funds into escrow
(define-public (deposit-funds (amount uint))
    (begin
        (asserts! (var-get project-initialized) err-not-initialized)
        (asserts! (is-client tx-sender) err-not-authorized)
        (asserts! (> amount u0) err-invalid-amount)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set total-escrow-amount (+ (var-get total-escrow-amount) amount))
        (ok amount)
    )
)

;; Create a new milestone
(define-public (create-milestone (description (string-ascii 256)) (amount uint))
    (let
        (
            (new-milestone-id (var-get milestone-nonce))
        )
        (asserts! (var-get project-initialized) err-not-initialized)
        (asserts! (is-authorized tx-sender) err-not-authorized)
        (asserts! (> amount u0) err-invalid-amount)
        (map-set milestones new-milestone-id
            {
                description: description,
                amount: amount,
                contractor-approved: false,
                client-approved: false,
                architect-approved: false,
                paid: false,
                created-at: stacks-block-height
            }
        )
        (var-set milestone-nonce (+ new-milestone-id u1))
        (ok new-milestone-id)
    )
)

;; Contractor approves a milestone
(define-public (contractor-approve (milestone-id uint))
    (let
        (
            (milestone (unwrap! (map-get? milestones milestone-id) err-milestone-not-found))
        )
        (asserts! (var-get project-initialized) err-not-initialized)
        (asserts! (is-contractor tx-sender) err-not-authorized)
        (asserts! (not (get paid milestone)) err-milestone-already-paid)
        (asserts! (not (get contractor-approved milestone)) err-already-approved)
        (map-set milestones milestone-id
            (merge milestone { contractor-approved: true })
        )
        (ok true)
    )
)

;; Client approves a milestone
(define-public (client-approve (milestone-id uint))
    (let
        (
            (milestone (unwrap! (map-get? milestones milestone-id) err-milestone-not-found))
        )
        (asserts! (var-get project-initialized) err-not-initialized)
        (asserts! (is-client tx-sender) err-not-authorized)
        (asserts! (not (get paid milestone)) err-milestone-already-paid)
        (asserts! (not (get client-approved milestone)) err-already-approved)
        (map-set milestones milestone-id
            (merge milestone { client-approved: true })
        )
        (ok true)
    )
)

;; Architect approves a milestone
(define-public (architect-approve (milestone-id uint))
    (let
        (
            (milestone (unwrap! (map-get? milestones milestone-id) err-milestone-not-found))
        )
        (asserts! (var-get project-initialized) err-not-initialized)
        (asserts! (is-architect tx-sender) err-not-authorized)
        (asserts! (not (get paid milestone)) err-milestone-already-paid)
        (asserts! (not (get architect-approved milestone)) err-already-approved)
        (map-set milestones milestone-id
            (merge milestone { architect-approved: true })
        )
        (ok true)
    )
)

;; Release payment for an approved milestone
(define-public (release-payment (milestone-id uint))
    (let
        (
            (milestone (unwrap! (map-get? milestones milestone-id) err-milestone-not-found))
            (payment-amount (get amount milestone))
        )
        (asserts! (var-get project-initialized) err-not-initialized)
        (asserts! (is-authorized tx-sender) err-not-authorized)
        (asserts! (not (get paid milestone)) err-milestone-already-paid)
        (asserts! (all-approved milestone-id) err-not-all-approved)
        (asserts! (>= (stx-get-balance (as-contract tx-sender)) payment-amount) err-insufficient-funds)
        (try! (as-contract (stx-transfer? payment-amount tx-sender (var-get contractor))))
        (map-set milestones milestone-id
            (merge milestone { paid: true })
        )
        (ok payment-amount)
    )
)

;; Emergency withdrawal - requires all three parties to approve (not implemented in this version)
;; This would need additional approval tracking for emergency scenarios
