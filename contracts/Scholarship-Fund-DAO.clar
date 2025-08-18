(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-not-member (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-already-applied (err u106))
(define-constant err-voting-ended (err u107))
(define-constant err-voting-active (err u108))

(define-data-var application-counter uint u0)
(define-data-var total-funds uint u0)
(define-data-var member-count uint u0)

(define-map dao-members principal bool)
(define-map applications
  { id: uint }
  {
    student: principal,
    amount: uint,
    description: (string-ascii 500),
    votes-for: uint,
    votes-against: uint,
    status: (string-ascii 20),
    created-at: uint,
    voting-end: uint
  }
)
(define-map student-applications principal uint)
(define-map votes { application-id: uint, voter: principal } bool)

(define-read-only (get-application (id uint))
  (map-get? applications { id: id })
)

(define-read-only (get-student-application (student principal))
  (map-get? student-applications student)
)

(define-read-only (has-voted (application-id uint) (voter principal))
  (is-some (map-get? votes { application-id: application-id, voter: voter }))
)

(define-read-only (is-dao-member (member principal))
  (default-to false (map-get? dao-members member))
)

(define-read-only (get-total-funds)
  (var-get total-funds)
)

(define-read-only (get-member-count)
  (var-get member-count)
)

(define-read-only (get-application-counter)
  (var-get application-counter)
)

(define-public (add-member (new-member principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (is-dao-member new-member)) err-already-voted)
    (map-set dao-members new-member true)
    (var-set member-count (+ (var-get member-count) u1))
    (ok true)
  )
)

(define-public (remove-member (member principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-dao-member member) err-not-member)
    (map-delete dao-members member)
    (var-set member-count (- (var-get member-count) u1))
    (ok true)
  )
)

(define-public (deposit-funds)
  (let ((amount (stx-get-balance tx-sender)))
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set total-funds (+ (var-get total-funds) amount))
    (ok amount)
  )
)

(define-public (apply-for-scholarship (amount uint) (description (string-ascii 500)))
  (let (
    (current-height stacks-block-height)
    (app-id (+ (var-get application-counter) u1))
  )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= amount (var-get total-funds)) err-insufficient-funds)
    (asserts! (is-none (get-student-application tx-sender)) err-already-applied)
    
    (map-set applications
      { id: app-id }
      {
        student: tx-sender,
        amount: amount,
        description: description,
        votes-for: u0,
        votes-against: u0,
        status: "pending",
        created-at: current-height,
        voting-end: (+ current-height u144)
      }
    )
    (map-set student-applications tx-sender app-id)
    (var-set application-counter app-id)
    (ok app-id)
  )
)

(define-public (vote (application-id uint) (support bool))
  (let (
    (application (unwrap! (get-application application-id) err-not-found))
    (current-height stacks-block-height)
  )
    (asserts! (is-dao-member tx-sender) err-not-member)
    (asserts! (not (has-voted application-id tx-sender)) err-already-voted)
    (asserts! (< current-height (get voting-end application)) err-voting-ended)
    
    (map-set votes { application-id: application-id, voter: tx-sender } true)
    
    (if support
      (map-set applications
        { id: application-id }
        (merge application { votes-for: (+ (get votes-for application) u1) })
      )
      (map-set applications
        { id: application-id }
        (merge application { votes-against: (+ (get votes-against application) u1) })
      )
    )
    (ok true)
  )
)

(define-public (finalize-application (application-id uint))
  (let (
    (application (unwrap! (get-application application-id) err-not-found))
    (current-height stacks-block-height)
    (votes-for (get votes-for application))
    (votes-against (get votes-against application))
    (total-votes (+ votes-for votes-against))
    (required-votes (/ (var-get member-count) u2))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (>= current-height (get voting-end application)) err-voting-active)
    (asserts! (is-eq (get status application) "pending") err-voting-ended)
    
    (if (and (>= total-votes required-votes) (> votes-for votes-against))
      (begin
        (try! (as-contract (stx-transfer? (get amount application) tx-sender (get student application))))
        (var-set total-funds (- (var-get total-funds) (get amount application)))
        (map-set applications
          { id: application-id }
          (merge application { status: "approved" })
        )
        (map-delete student-applications (get student application))
        (ok "approved")
      )
      (begin
        (map-set applications
          { id: application-id }
          (merge application { status: "rejected" })
        )
        (map-delete student-applications (get student application))
        (ok "rejected")
      )
    )
  )
)

(define-public (withdraw-funds (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= amount (var-get total-funds)) err-insufficient-funds)
    (try! (as-contract (stx-transfer? amount tx-sender contract-owner)))
    (var-set total-funds (- (var-get total-funds) amount))
    (ok amount)
  )
)

(map-set dao-members contract-owner true)
(var-set member-count u1)
