;; Electronics Verification Ledger Smart Contract
;; A blockchain-based system for tracking electronic device ownership and preventing theft resale

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-device-stolen (err u104))
(define-constant err-invalid-serial (err u105))
(define-constant err-invalid-transfer (err u106))
(define-constant err-not-stolen (err u107))
(define-constant err-invalid-input (err u108))
(define-constant err-max-history-reached (err u109))

;; Data Variables
(define-data-var device-counter uint u0)
(define-data-var transfer-counter uint u0)
(define-data-var theft-report-counter uint u0)

;; Data Maps

;; Main device registry mapping serial numbers to device records
(define-map devices
  { serial-number: (string-ascii 64) }
  {
    device-id: uint,
    owner: principal,
    manufacturer: (string-ascii 50),
    model: (string-ascii 50),
    device-type: (string-ascii 30),
    purchase-date: uint,
    registration-date: uint,
    is-stolen: bool,
    theft-report-id: (optional uint),
    last-verified: uint,
    metadata-hash: (string-ascii 64)
  }
)

;; Mapping device IDs to serial numbers for reverse lookup
(define-map device-id-to-serial
  { device-id: uint }
  { serial-number: (string-ascii 64) }
)

;; Ownership history tracking all transfers
(define-map ownership-history
  { device-id: uint, transfer-id: uint }
  {
    from-owner: principal,
    to-owner: principal,
    transfer-date: uint,
    transfer-type: (string-ascii 20),
    notes: (string-ascii 200)
  }
)

;; Count of transfers per device
(define-map device-transfer-count
  { device-id: uint }
  { count: uint }
)

;; Theft reports with detailed information
(define-map theft-reports
  { report-id: uint }
  {
    device-id: uint,
    reporter: principal,
    report-date: uint,
    incident-date: uint,
    location: (string-ascii 100),
    police-report-number: (string-ascii 50),
    description: (string-ascii 300),
    is-resolved: bool,
    resolution-date: (optional uint)
  }
)

;; Owner's device list - tracks which devices are owned by each principal
(define-map owner-device-list
  { owner: principal, index: uint }
  { device-id: uint }
)

;; Count of devices owned by each principal
(define-map owner-device-count
  { owner: principal }
  { count: uint }
)

;; Verification log for tracking device checks
(define-map verification-log
  { device-id: uint, verification-id: uint }
  {
    verifier: principal,
    verification-date: uint,
    verification-type: (string-ascii 30),
    result: (string-ascii 50)
  }
)

;; Count of verifications per device
(define-map device-verification-count
  { device-id: uint }
  { count: uint }
)

;; Private Functions

;; Get the next device ID
(define-private (get-next-device-id)
  (let ((current-id (var-get device-counter)))
    (var-set device-counter (+ current-id u1))
    current-id
  )
)

;; Get the next transfer ID
(define-private (get-next-transfer-id)
  (let ((current-id (var-get transfer-counter)))
    (var-set transfer-counter (+ current-id u1))
    current-id
  )
)

;; Get the next theft report ID
(define-private (get-next-theft-report-id)
  (let ((current-id (var-get theft-report-counter)))
    (var-set theft-report-counter (+ current-id u1))
    current-id
  )
)

;; Add device to owner's list
(define-private (add-device-to-owner (owner principal) (device-id uint))
  (let (
    (current-count (default-to u0 (get count (map-get? owner-device-count { owner: owner }))))
  )
    (map-set owner-device-list
      { owner: owner, index: current-count }
      { device-id: device-id }
    )
    (map-set owner-device-count
      { owner: owner }
      { count: (+ current-count u1) }
    )
    true
  )
)

;; Remove device from owner's list
(define-private (remove-device-from-owner (owner principal) (device-id uint))
  (let (
    (current-count (default-to u0 (get count (map-get? owner-device-count { owner: owner }))))
  )
    (if (> current-count u0)
      (begin
        (map-set owner-device-count
          { owner: owner }
          { count: (- current-count u1) }
        )
        true
      )
      false
    )
  )
)

;; Record ownership transfer in history
(define-private (record-transfer (device-id uint) (from-owner principal) (to-owner principal) (transfer-type (string-ascii 20)) (notes (string-ascii 200)))
  (let (
    (transfer-id (get-next-transfer-id))
    (current-count (default-to u0 (get count (map-get? device-transfer-count { device-id: device-id }))))
    (current-height burn-block-height)
  )
    (map-set ownership-history
      { device-id: device-id, transfer-id: transfer-id }
      {
        from-owner: from-owner,
        to-owner: to-owner,
        transfer-date: current-height,
        transfer-type: transfer-type,
        notes: notes
      }
    )
    (map-set device-transfer-count
      { device-id: device-id }
      { count: (+ current-count u1) }
    )
    transfer-id
  )
)

;; Public Functions

;; Register a new device on the blockchain
(define-public (register-device 
  (serial-number (string-ascii 64))
  (manufacturer (string-ascii 50))
  (model (string-ascii 50))
  (device-type (string-ascii 30))
  (purchase-date uint)
  (metadata-hash (string-ascii 64))
)
  (let (
    (device-id (get-next-device-id))
    (current-height burn-block-height)
  )
    ;; Check if device already exists
    (asserts! (is-none (map-get? devices { serial-number: serial-number })) err-already-exists)
    ;; Validate serial number is not empty
    (asserts! (> (len serial-number) u0) err-invalid-serial)
    
    ;; Create device record
    (map-set devices
      { serial-number: serial-number }
      {
        device-id: device-id,
        owner: tx-sender,
        manufacturer: manufacturer,
        model: model,
        device-type: device-type,
        purchase-date: purchase-date,
        registration-date: current-height,
        is-stolen: false,
        theft-report-id: none,
        last-verified: current-height,
        metadata-hash: metadata-hash
      }
    )
    
    ;; Create reverse lookup
    (map-set device-id-to-serial
      { device-id: device-id }
      { serial-number: serial-number }
    )
    
    ;; Add to owner's device list
    (add-device-to-owner tx-sender device-id)
    
    ;; Record initial ownership
    (record-transfer device-id tx-sender tx-sender "registration" "Initial device registration")
    
    (ok device-id)
  )
)

;; Transfer device ownership to a new owner
(define-public (transfer-ownership
  (serial-number (string-ascii 64))
  (new-owner principal)
  (notes (string-ascii 200))
)
  (let (
    (device (unwrap! (map-get? devices { serial-number: serial-number }) err-not-found))
    (device-id (get device-id device))
    (current-owner (get owner device))
    (current-height burn-block-height)
  )
    ;; Verify caller is current owner
    (asserts! (is-eq tx-sender current-owner) err-unauthorized)
    ;; Verify device is not stolen
    (asserts! (not (get is-stolen device)) err-device-stolen)
    ;; Verify new owner is different
    (asserts! (not (is-eq current-owner new-owner)) err-invalid-transfer)
    
    ;; Update device owner
    (map-set devices
      { serial-number: serial-number }
      (merge device { 
        owner: new-owner,
        last-verified: current-height
      })
    )
    
    ;; Remove from old owner's list
    (remove-device-from-owner current-owner device-id)
    
    ;; Add to new owner's list
    (add-device-to-owner new-owner device-id)
    
    ;; Record transfer in history
    (record-transfer device-id current-owner new-owner "transfer" notes)
    
    (ok true)
  )
)

;; Report a device as stolen
(define-public (report-stolen
  (serial-number (string-ascii 64))
  (incident-date uint)
  (location (string-ascii 100))
  (police-report-number (string-ascii 50))
  (description (string-ascii 300))
)
  (let (
    (device (unwrap! (map-get? devices { serial-number: serial-number }) err-not-found))
    (device-id (get device-id device))
    (current-owner (get owner device))
    (report-id (get-next-theft-report-id))
    (current-height burn-block-height)
  )
    ;; Verify caller is current owner
    (asserts! (is-eq tx-sender current-owner) err-unauthorized)
    ;; Verify device is not already marked stolen
    (asserts! (not (get is-stolen device)) err-device-stolen)
    
    ;; Create theft report
    (map-set theft-reports
      { report-id: report-id }
      {
        device-id: device-id,
        reporter: tx-sender,
        report-date: current-height,
        incident-date: incident-date,
        location: location,
        police-report-number: police-report-number,
        description: description,
        is-resolved: false,
        resolution-date: none
      }
    )
    
    ;; Update device status
    (map-set devices
      { serial-number: serial-number }
      (merge device {
        is-stolen: true,
        theft-report-id: (some report-id),
        last-verified: current-height
      })
    )
    
    (ok report-id)
  )
)

;; Report a stolen device as recovered
(define-public (report-recovered
  (serial-number (string-ascii 64))
  (notes (string-ascii 200))
)
  (let (
    (device (unwrap! (map-get? devices { serial-number: serial-number }) err-not-found))
    (device-id (get device-id device))
    (current-owner (get owner device))
    (report-id (unwrap! (get theft-report-id device) err-not-stolen))
    (current-height burn-block-height)
  )
    ;; Verify caller is current owner
    (asserts! (is-eq tx-sender current-owner) err-unauthorized)
    ;; Verify device is marked as stolen
    (asserts! (get is-stolen device) err-not-stolen)
    
    ;; Get theft report
    (let (
      (theft-report (unwrap! (map-get? theft-reports { report-id: report-id }) err-not-found))
    )
      ;; Update theft report status
      (map-set theft-reports
        { report-id: report-id }
        (merge theft-report {
          is-resolved: true,
          resolution-date: (some current-height)
        })
      )
      
      ;; Update device status
      (map-set devices
        { serial-number: serial-number }
        (merge device {
          is-stolen: false,
          last-verified: current-height
        })
      )
      
      (ok true)
    )
  )
)

;; Update device metadata
(define-public (update-device-info
  (serial-number (string-ascii 64))
  (metadata-hash (string-ascii 64))
)
  (let (
    (device (unwrap! (map-get? devices { serial-number: serial-number }) err-not-found))
    (current-owner (get owner device))
    (current-height burn-block-height)
  )
    ;; Verify caller is current owner
    (asserts! (is-eq tx-sender current-owner) err-unauthorized)
    
    ;; Update device metadata
    (map-set devices
      { serial-number: serial-number }
      (merge device {
        metadata-hash: metadata-hash,
        last-verified: current-height
      })
    )
    
    (ok true)
  )
)

;; Log a verification check
(define-public (log-verification
  (serial-number (string-ascii 64))
  (verification-type (string-ascii 30))
  (result (string-ascii 50))
)
  (let (
    (device (unwrap! (map-get? devices { serial-number: serial-number }) err-not-found))
    (device-id (get device-id device))
    (current-count (default-to u0 (get count (map-get? device-verification-count { device-id: device-id }))))
    (current-height burn-block-height)
  )
    ;; Record verification
    (map-set verification-log
      { device-id: device-id, verification-id: current-count }
      {
        verifier: tx-sender,
        verification-date: current-height,
        verification-type: verification-type,
        result: result
      }
    )
    
    ;; Update verification count
    (map-set device-verification-count
      { device-id: device-id }
      { count: (+ current-count u1) }
    )
    
    ;; Update last verified timestamp
    (map-set devices
      { serial-number: serial-number }
      (merge device { last-verified: current-height })
    )
    
    (ok current-count)
  )
)

;; Read-Only Functions

;; Get complete device information
(define-read-only (get-device-info (serial-number (string-ascii 64)))
  (ok (map-get? devices { serial-number: serial-number }))
)

;; Get device by ID
(define-read-only (get-device-by-id (device-id uint))
  (let (
    (serial-data (map-get? device-id-to-serial { device-id: device-id }))
  )
    (match serial-data
      serial-record (get-device-info (get serial-number serial-record))
      (ok none)
    )
  )
)

;; Check if device is stolen
(define-read-only (is-device-stolen (serial-number (string-ascii 64)))
  (match (map-get? devices { serial-number: serial-number })
    device (ok (get is-stolen device))
    err-not-found
  )
)

;; Verify ownership of a device
(define-read-only (verify-ownership (serial-number (string-ascii 64)) (claimed-owner principal))
  (match (map-get? devices { serial-number: serial-number })
    device (ok (is-eq (get owner device) claimed-owner))
    err-not-found
  )
)

;; Get ownership history for a device
(define-read-only (get-ownership-history (serial-number (string-ascii 64)) (transfer-id uint))
  (match (map-get? devices { serial-number: serial-number })
    device (ok (map-get? ownership-history { device-id: (get device-id device), transfer-id: transfer-id }))
    err-not-found
  )
)

;; Get transfer count for a device
(define-read-only (get-transfer-count (serial-number (string-ascii 64)))
  (match (map-get? devices { serial-number: serial-number })
    device (ok (default-to u0 (get count (map-get? device-transfer-count { device-id: (get device-id device) }))))
    err-not-found
  )
)

;; Get theft report details
(define-read-only (get-theft-report (report-id uint))
  (ok (map-get? theft-reports { report-id: report-id }))
)

;; Get device theft report
(define-read-only (get-device-theft-report (serial-number (string-ascii 64)))
  (match (map-get? devices { serial-number: serial-number })
    device
      (match (get theft-report-id device)
        report-id (ok (map-get? theft-reports { report-id: report-id }))
        (ok none)
      )
    err-not-found
  )
)

;; Get devices owned by a principal
(define-read-only (get-owner-device (owner principal) (index uint))
  (ok (map-get? owner-device-list { owner: owner, index: index }))
)

;; Get count of devices owned by a principal
(define-read-only (get-owner-device-count (owner principal))
  (ok (default-to u0 (get count (map-get? owner-device-count { owner: owner }))))
)

;; Get verification log entry
(define-read-only (get-verification (serial-number (string-ascii 64)) (verification-id uint))
  (match (map-get? devices { serial-number: serial-number })
    device (ok (map-get? verification-log { device-id: (get device-id device), verification-id: verification-id }))
    err-not-found
  )
)

;; Get verification count for a device
(define-read-only (get-verification-count (serial-number (string-ascii 64)))
  (match (map-get? devices { serial-number: serial-number })
    device (ok (default-to u0 (get count (map-get? device-verification-count { device-id: (get device-id device) }))))
    err-not-found
  )
)

;; Get current device counter
(define-read-only (get-total-devices)
  (ok (var-get device-counter))
)

;; Get current transfer counter
(define-read-only (get-total-transfers)
  (ok (var-get transfer-counter))
)

;; Get current theft report counter
(define-read-only (get-total-theft-reports)
  (ok (var-get theft-report-counter))
)

;; title: electronics-ledger
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

