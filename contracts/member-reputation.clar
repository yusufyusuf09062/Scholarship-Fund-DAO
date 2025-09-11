(define-constant err-not-member (err u200))
(define-constant err-owner-only (err u201))
(define-constant err-invalid-score (err u202))
(define-constant contract-owner tx-sender)

(define-data-var total-reputation uint u0)
(define-data-var reputation-decay-rate uint u5)
(define-data-var max-reputation-per-action uint u10)

(define-map member-reputation principal uint)
(define-map member-activity-count principal uint)
(define-map last-activity-block principal uint)

(define-read-only (get-member-reputation (member principal))
  (default-to u0 (map-get? member-reputation member))
)

(define-read-only (get-member-activity-count (member principal))
  (default-to u0 (map-get? member-activity-count member))
)

(define-read-only (get-voting-weight (member principal))
  (let ((reputation (get-member-reputation member)))
    (if (> reputation u0)
      (+ u1 (/ reputation u20))
      u1
    )
  )
)

(define-read-only (get-reputation-tier (member principal))
  (let ((reputation (get-member-reputation member)))
    (if (>= reputation u100) "elite"
      (if (>= reputation u50) "experienced"
        (if (>= reputation u20) "active"
          "newcomer"
        )
      )
    )
  )
)

(define-read-only (get-total-reputation)
  (var-get total-reputation)
)

(define-public (record-activity (member principal) (activity-type (string-ascii 20)))
  (let (
    (current-reputation (get-member-reputation member))
    (activity-count (get-member-activity-count member))
    (blocks-since-last (- stacks-block-height 
                         (default-to stacks-block-height 
                                   (map-get? last-activity-block member))))
    (decay-amount (if (< current-reputation (/ blocks-since-last u1000)) 
                      current-reputation 
                      (/ blocks-since-last u1000)))
    (adjusted-reputation (- current-reputation decay-amount))
    (reputation-gain (var-get max-reputation-per-action))
    (new-reputation (+ adjusted-reputation reputation-gain))
  )
    (map-set member-reputation member new-reputation)
    (map-set member-activity-count member (+ activity-count u1))
    (map-set last-activity-block member stacks-block-height)
    (var-set total-reputation (+ (var-get total-reputation) reputation-gain))
    (ok new-reputation)
  )
)

(define-public (update-decay-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set reputation-decay-rate new-rate)
    (ok true)
  )
)

(define-public (reset-member-reputation (member principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (let ((old-reputation (get-member-reputation member)))
      (map-set member-reputation member u0)
      (map-set member-activity-count member u0)
      (var-set total-reputation (- (var-get total-reputation) old-reputation))
      (ok true)
    )
  )
)
