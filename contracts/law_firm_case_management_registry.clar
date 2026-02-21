;; title: law_firm_case_management_registry
;; version: 1.0.0
;; summary: Smart contract for Law Firm Case Management Registry

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-STATUS u400)
(define-constant ERR-CASE-EXISTS u409)

(define-data-var case-counter uint u0)
(define-data-var total-billable-hours uint u0)

(define-map cases
  { case-id: uint }
  {
    case-name: (string-ascii 100),
    client-name: (string-ascii 80),
    status: (string-ascii 20),
    assigned-attorney: principal,
    created-at: uint,
    billable-hours: uint,
    case-value: uint
  }
)

(define-map case-notes
  { case-id: uint, note-index: uint }
  { note: (string-utf8 500), created-at: uint }
)

(define-map attorney-cases
  { attorney: principal }
  { case-ids: (list 50 uint) }
)

(define-public (create-case (case-name (string-ascii 100)) (client-name (string-ascii 80)) (attorney principal) (case-value uint))
  (let ((new-case-id (+ (var-get case-counter) u1)))
    (if (is-eq tx-sender CONTRACT-OWNER)
      (begin
        (map-set cases
          { case-id: new-case-id }
          {
            case-name: case-name,
            client-name: client-name,
            status: "open",
            assigned-attorney: attorney,
            created-at: burn-block-height,
            billable-hours: u0,
            case-value: case-value
          }
        )
        (var-set case-counter new-case-id)
        (ok new-case-id)
      )
      (err ERR-UNAUTHORIZED)
    )
  )
)

(define-public (update-case-status (case-id uint) (new-status (string-ascii 20)))
  (let ((case-data (map-get? cases { case-id: case-id })))
    (match case-data
      case-info
        (if (is-eq tx-sender CONTRACT-OWNER)
          (begin
            (map-set cases
              { case-id: case-id }
              (merge case-info { status: new-status })
            )
            (ok true)
          )
          (err ERR-UNAUTHORIZED)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (add-billable-hours (case-id uint) (hours uint))
  (let ((case-data (map-get? cases { case-id: case-id })))
    (match case-data
      case-info
        (if (is-eq (get assigned-attorney case-info) tx-sender)
          (begin
            (map-set cases
              { case-id: case-id }
              (merge case-info { billable-hours: (+ (get billable-hours case-info) hours) })
            )
            (var-set total-billable-hours (+ (var-get total-billable-hours) hours))
            (ok true)
          )
          (err ERR-UNAUTHORIZED)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (add-case-note (case-id uint) (note (string-utf8 500)))
  (let ((case-data (map-get? cases { case-id: case-id })) (note-idx u0))
    (match case-data
      case-info
        (begin
          (map-set case-notes
            { case-id: case-id, note-index: note-idx }
            { note: note, created-at: burn-block-height }
          )
          (ok true)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-case-details (case-id uint))
  (map-get? cases { case-id: case-id })
)

(define-read-only (get-case-billable-hours (case-id uint))
  (let ((case-data (map-get? cases { case-id: case-id })))
    (match case-data
      case-info (ok (get billable-hours case-info))
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-total-billable-hours)
  (ok (var-get total-billable-hours))
)
