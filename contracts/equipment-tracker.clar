;; Medical Device Distribution Contract
;; Manages equipment supply platform with inventory management and regulatory compliance

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-DEVICE-NOT-FOUND (err u101))
(define-constant ERR-INVALID-QUANTITY (err u102))
(define-constant ERR-COMPLIANCE-FAILED (err u103))

;; Data structures
(define-map devices
  { device-id: uint }
  {
    model: (string-ascii 64),
    manufacturer: (string-ascii 64),
    quantity: uint,
    regulatory-status: (string-ascii 20),
    last-service: uint,
    distributor: principal
  }
)

(define-map service-records
  { device-id: uint, service-id: uint }
  {
    service-date: uint,
    technician: principal,
    status: (string-ascii 20),
    next-service: uint
  }
)

(define-data-var next-device-id uint u1)
(define-data-var next-service-id uint u1)

;; Register new medical device
(define-public (register-device (model (string-ascii 64)) (manufacturer (string-ascii 64)) (quantity uint) (regulatory-status (string-ascii 20)))
  (let ((device-id (var-get next-device-id)))
    (asserts! (> quantity u0) ERR-INVALID-QUANTITY)
    (map-set devices
      { device-id: device-id }
      {
        model: model,
        manufacturer: manufacturer,
        quantity: quantity,
        regulatory-status: regulatory-status,
        last-service: u0,
        distributor: tx-sender
      }
    )
    (var-set next-device-id (+ device-id u1))
    (ok device-id)
  )
)

;; Update inventory quantity
(define-public (update-inventory (device-id uint) (new-quantity uint))
  (let ((device (unwrap! (map-get? devices { device-id: device-id }) ERR-DEVICE-NOT-FOUND)))
    (asserts! (is-eq (get distributor device) tx-sender) ERR-UNAUTHORIZED)
    (map-set devices
      { device-id: device-id }
      (merge device { quantity: new-quantity })
    )
    (ok true)
  )
)

;; Record service maintenance
(define-public (record-service (device-id uint) (technician principal) (status (string-ascii 20)) (next-service uint))
  (let 
    (
      (device (unwrap! (map-get? devices { device-id: device-id }) ERR-DEVICE-NOT-FOUND))
      (service-id (var-get next-service-id))
    )
    (asserts! (is-eq (get distributor device) tx-sender) ERR-UNAUTHORIZED)
    (map-set service-records
      { device-id: device-id, service-id: service-id }
      {
        service-date: u0,
        technician: technician,
        status: status,
        next-service: next-service
      }
    )
    (map-set devices
      { device-id: device-id }
      (merge device { last-service: u0 })
    )
    (var-set next-service-id (+ service-id u1))
    (ok service-id)
  )
)

;; Update regulatory compliance status
(define-public (update-compliance (device-id uint) (new-status (string-ascii 20)))
  (let ((device (unwrap! (map-get? devices { device-id: device-id }) ERR-DEVICE-NOT-FOUND)))
    (asserts! (is-eq (get distributor device) tx-sender) ERR-UNAUTHORIZED)
    (map-set devices
      { device-id: device-id }
      (merge device { regulatory-status: new-status })
    )
    (ok true)
  )
)

;; Get device information
(define-read-only (get-device (device-id uint))
  (map-get? devices { device-id: device-id })
)

;; Get service record
(define-read-only (get-service-record (device-id uint) (service-id uint))
  (map-get? service-records { device-id: device-id, service-id: service-id })
)

;; Get next device ID
(define-read-only (get-next-device-id)
  (var-get next-device-id)
)
