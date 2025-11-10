(define-constant err-owner-only (err u400))
(define-constant err-not-found (err u401))
(define-constant err-invalid-milestone (err u402))
(define-constant err-already-verified (err u403))
(define-constant err-insufficient-funds (err u404))
(define-constant err-milestone-not-ready (err u405))

(define-data-var milestone-counter uint u0)
(define-data-var contract-owner principal tx-sender)

(define-map scholarship-milestones
  { scholarship-id: uint }
  {
    student: principal,
    total-amount: uint,
    installments: uint,
    amount-per-installment: uint,
    completed-milestones: uint,
    current-milestone: uint,
    status: (string-ascii 20)
  }
)

(define-map milestone-proofs
  { scholarship-id: uint, milestone-number: uint }
  {
    proof-hash: (buff 32),
    verified: bool,
    verified-at: (optional uint),
    verifier: (optional principal)
  }
)

(define-map disbursements
  { scholarship-id: uint, installment: uint }
  {
    amount: uint,
    disbursed: bool,
    disbursed-at: (optional uint)
  }
)

(define-read-only (get-scholarship-milestones (scholarship-id uint))
  (map-get? scholarship-milestones { scholarship-id: scholarship-id })
)

(define-read-only (get-milestone-proof (scholarship-id uint) (milestone-number uint))
  (map-get? milestone-proofs { scholarship-id: scholarship-id, milestone-number: milestone-number })
)

(define-read-only (get-disbursement-info (scholarship-id uint) (installment uint))
  (map-get? disbursements { scholarship-id: scholarship-id, installment: installment })
)

(define-read-only (calculate-progress (scholarship-id uint))
  (let ((scholarship (map-get? scholarship-milestones { scholarship-id: scholarship-id })))
    (match scholarship
      s (ok (/ (* (get completed-milestones s) u100) (get installments s)))
      (err err-not-found)
    )
  )
)

(define-public (create-milestone-scholarship (student principal) (total-amount uint) (installments uint))
  (let (
    (scholarship-id (+ (var-get milestone-counter) u1))
    (amount-per-installment (/ total-amount installments))
  )
    (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
    (asserts! (and (> total-amount u0) (> installments u0)) err-invalid-milestone)
    (map-set scholarship-milestones
      { scholarship-id: scholarship-id }
      {
        student: student,
        total-amount: total-amount,
        installments: installments,
        amount-per-installment: amount-per-installment,
        completed-milestones: u0,
        current-milestone: u1,
        status: "active"
      }
    )
    (var-set milestone-counter scholarship-id)
    (ok scholarship-id)
  )
)

(define-public (submit-milestone-proof (scholarship-id uint) (milestone-number uint) (proof-hash (buff 32)))
  (let ((scholarship (unwrap! (get-scholarship-milestones scholarship-id) err-not-found)))
    (asserts! (is-eq tx-sender (get student scholarship)) err-owner-only)
    (asserts! (is-eq milestone-number (get current-milestone scholarship)) err-invalid-milestone)
    (map-set milestone-proofs
      { scholarship-id: scholarship-id, milestone-number: milestone-number }
      {
        proof-hash: proof-hash,
        verified: false,
        verified-at: none,
        verifier: none
      }
    )
    (ok true)
  )
)

(define-public (verify-milestone (scholarship-id uint) (milestone-number uint))
  (let (
    (scholarship (unwrap! (get-scholarship-milestones scholarship-id) err-not-found))
    (proof (unwrap! (get-milestone-proof scholarship-id milestone-number) err-not-found))
  )
    (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
    (asserts! (not (get verified proof)) err-already-verified)
    (map-set milestone-proofs
      { scholarship-id: scholarship-id, milestone-number: milestone-number }
      (merge proof { 
        verified: true, 
        verified-at: (some stacks-block-height),
        verifier: (some tx-sender)
      })
    )
    (map-set scholarship-milestones
      { scholarship-id: scholarship-id }
      (merge scholarship { 
        completed-milestones: (+ (get completed-milestones scholarship) u1),
        current-milestone: (+ (get current-milestone scholarship) u1)
      })
    )
    (ok true)
  )
)

(define-public (disburse-installment (scholarship-id uint) (installment uint))
  (let (
    (scholarship (unwrap! (get-scholarship-milestones scholarship-id) err-not-found))
    (disbursement (default-to 
      { amount: u0, disbursed: false, disbursed-at: none }
      (get-disbursement-info scholarship-id installment)
    ))
  )
    (asserts! (is-eq tx-sender (var-get contract-owner)) err-owner-only)
    (asserts! (not (get disbursed disbursement)) err-already-verified)
    (asserts! (>= (get completed-milestones scholarship) installment) err-milestone-not-ready)
    (map-set disbursements
      { scholarship-id: scholarship-id, installment: installment }
      {
        amount: (get amount-per-installment scholarship),
        disbursed: true,
        disbursed-at: (some stacks-block-height)
      }
    )
    (ok (get amount-per-installment scholarship))
  )
)
