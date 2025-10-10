(define-constant err-owner-only (err u300))
(define-constant err-invalid-amount (err u301))
(define-constant err-no-donations (err u302))

(define-constant tier-bronze u1000000)
(define-constant tier-silver u5000000)
(define-constant tier-gold u10000000)
(define-constant tier-platinum u25000000)

(define-data-var total-donations-all-time uint u0)
(define-data-var total-unique-donors uint u0)
(define-data-var contract-owner principal tx-sender)

(define-map donor-lifetime-total principal uint)
(define-map donor-donation-count principal uint)
(define-map donor-scholarships-funded principal uint)
(define-map donor-first-donation-block principal uint)
(define-map donor-last-donation-block principal uint)

(define-read-only (get-donor-lifetime-total (donor principal))
  (default-to u0 (map-get? donor-lifetime-total donor))
)

(define-read-only (get-donor-donation-count (donor principal))
  (default-to u0 (map-get? donor-donation-count donor))
)

(define-read-only (get-scholarships-funded (donor principal))
  (default-to u0 (map-get? donor-scholarships-funded donor))
)

(define-read-only (get-donor-tier (donor principal))
  (let ((total (get-donor-lifetime-total donor)))
    (if (>= total tier-platinum) "platinum"
      (if (>= total tier-gold) "gold"
        (if (>= total tier-silver) "silver"
          (if (>= total tier-bronze) "bronze"
            "newcomer"
          )
        )
      )
    )
  )
)

(define-read-only (get-donor-stats (donor principal))
  (ok {
    lifetime-total: (get-donor-lifetime-total donor),
    donation-count: (get-donor-donation-count donor),
    scholarships-funded: (get-scholarships-funded donor),
    tier: (get-donor-tier donor),
    first-donation: (map-get? donor-first-donation-block donor),
    last-donation: (map-get? donor-last-donation-block donor)
  })
)

(define-read-only (get-global-stats)
  (ok {
    total-donations: (var-get total-donations-all-time),
    unique-donors: (var-get total-unique-donors)
  })
)

(define-public (record-donation (donor principal) (amount uint))
  (let (
    (current-total (get-donor-lifetime-total donor))
    (current-count (get-donor-donation-count donor))
    (is-first-donation (is-eq current-count u0))
  )
    (asserts! (> amount u0) err-invalid-amount)
    (map-set donor-lifetime-total donor (+ current-total amount))
    (map-set donor-donation-count donor (+ current-count u1))
    (map-set donor-last-donation-block donor stacks-block-height)
    (if is-first-donation
      (begin
        (map-set donor-first-donation-block donor stacks-block-height)
        (var-set total-unique-donors (+ (var-get total-unique-donors) u1))
        true
      )
      true
    )
    (var-set total-donations-all-time (+ (var-get total-donations-all-time) amount))
    (ok true)
  )
)

(define-public (increment-scholarships-funded (donor principal))
  (let ((current-count (get-scholarships-funded donor)))
    (map-set donor-scholarships-funded donor (+ current-count u1))
    (ok true)
  )
)
