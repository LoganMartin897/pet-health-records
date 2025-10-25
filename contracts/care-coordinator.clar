;; Care Coordinator Contract
;; Manages appointments, insurance claims, prescriptions, and care coordination

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-authorized (err u201))
(define-constant err-not-found (err u202))
(define-constant err-invalid-data (err u203))
(define-constant err-already-exists (err u204))
(define-constant err-appointment-conflict (err u205))

;; Data Variables
(define-data-var appointment-id-nonce uint u0)
(define-data-var claim-id-nonce uint u0)
(define-data-var prescription-id-nonce uint u0)
(define-data-var clinic-id-nonce uint u0)
(define-data-var alert-id-nonce uint u0)

;; Data Maps
(define-map appointments
  { appointment-id: uint }
  {
    pet-owner: principal,
    pet-id: uint,
    appointment-type: (string-ascii 50),
    clinic-id: uint,
    veterinarian: (string-ascii 100),
    scheduled-date: uint,
    duration: uint,
    status: (string-ascii 20),
    reason: (string-ascii 200),
    notes: (string-ascii 200),
    created-at: uint
  }
)

(define-map clinics
  { clinic-id: uint }
  {
    name: (string-ascii 100),
    address: (string-ascii 200),
    phone: (string-ascii 20),
    specialty: (string-ascii 50),
    verified: bool,
    registered-at: uint,
    registered-by: principal
  }
)

(define-map insurance-claims
  { claim-id: uint }
  {
    pet-owner: principal,
    pet-id: uint,
    claim-type: (string-ascii 50),
    provider: (string-ascii 100),
    policy-number: (string-ascii 50),
    claim-amount: uint,
    claim-date: uint,
    status: (string-ascii 20),
    diagnosis-code: (string-ascii 20),
    treatment-description: (string-ascii 200),
    submitted-at: uint
  }
)

(define-map prescriptions
  { prescription-id: uint }
  {
    pet-owner: principal,
    pet-id: uint,
    medication-name: (string-ascii 50),
    dosage: (string-ascii 30),
    quantity: uint,
    refills-authorized: uint,
    refills-used: uint,
    prescribing-vet: (string-ascii 100),
    pharmacy: (string-ascii 100),
    prescribed-date: uint,
    expiration-date: uint,
    status: (string-ascii 20)
  }
)

(define-map referrals
  { referral-id: uint }
  {
    pet-owner: principal,
    pet-id: uint,
    referring-vet: (string-ascii 100),
    specialist-type: (string-ascii 50),
    specialist-clinic: uint,
    reason: (string-ascii 200),
    urgency: (string-ascii 20),
    status: (string-ascii 20),
    created-at: uint
  }
)

(define-map lost-pet-alerts
  { alert-id: uint }
  {
    pet-owner: principal,
    pet-id: uint,
    last-seen-location: (string-ascii 200),
    last-seen-date: uint,
    description: (string-ascii 300),
    medical-needs: (string-ascii 200),
    contact-info: (string-ascii 100),
    status: (string-ascii 20),
    created-at: uint
  }
)

(define-map appointment-reminders
  { appointment-id: uint }
  { reminded: bool, reminder-sent-at: uint }
)

;; Private Functions
(define-private (is-valid-status (status (string-ascii 20)))
  (or
    (is-eq status "scheduled")
    (or (is-eq status "completed")
    (or (is-eq status "cancelled")
    (is-eq status "pending")))
  )
)

;; Public Functions

;; Register a veterinary clinic
(define-public (register-clinic (name (string-ascii 100)) (address (string-ascii 200)) 
                               (phone (string-ascii 20)) (specialty (string-ascii 50)))
  (let
    (
      (new-clinic-id (+ (var-get clinic-id-nonce) u1))
    )
    (asserts! (> (len name) u0) err-invalid-data)
    (asserts! (> (len address) u0) err-invalid-data)
    (map-set clinics
      { clinic-id: new-clinic-id }
      {
        name: name,
        address: address,
        phone: phone,
        specialty: specialty,
        verified: false,
        registered-at: stacks-block-height,
        registered-by: tx-sender
      }
    )
    (var-set clinic-id-nonce new-clinic-id)
    (ok new-clinic-id)
  )
)

;; Schedule an appointment
(define-public (schedule-appointment (pet-id uint) (appointment-type (string-ascii 50)) 
                                    (clinic-id uint) (veterinarian (string-ascii 100))
                                    (scheduled-date uint) (duration uint) (reason (string-ascii 200)))
  (let
    (
      (new-appointment-id (+ (var-get appointment-id-nonce) u1))
    )
    (asserts! (is-some (map-get? clinics { clinic-id: clinic-id })) err-not-found)
    (asserts! (> scheduled-date stacks-block-height) err-invalid-data)
    (map-set appointments
      { appointment-id: new-appointment-id }
      {
        pet-owner: tx-sender,
        pet-id: pet-id,
        appointment-type: appointment-type,
        clinic-id: clinic-id,
        veterinarian: veterinarian,
        scheduled-date: scheduled-date,
        duration: duration,
        status: "scheduled",
        reason: reason,
        notes: "",
        created-at: stacks-block-height
      }
    )
    (var-set appointment-id-nonce new-appointment-id)
    (ok new-appointment-id)
  )
)

;; Update appointment status
(define-public (update-appointment-status (appointment-id uint) (new-status (string-ascii 20)) (notes (string-ascii 200)))
  (let
    (
      (appointment (unwrap! (map-get? appointments { appointment-id: appointment-id }) err-not-found))
    )
    (asserts! (is-eq (get pet-owner appointment) tx-sender) err-not-authorized)
    (asserts! (is-valid-status new-status) err-invalid-data)
    (map-set appointments
      { appointment-id: appointment-id }
      (merge appointment { status: new-status, notes: notes })
    )
    (ok true)
  )
)

;; Submit insurance claim
(define-public (submit-insurance-claim (pet-id uint) (claim-type (string-ascii 50)) 
                                      (provider (string-ascii 100)) (policy-number (string-ascii 50))
                                      (claim-amount uint) (diagnosis-code (string-ascii 20))
                                      (treatment-description (string-ascii 200)))
  (let
    (
      (new-claim-id (+ (var-get claim-id-nonce) u1))
    )
    (asserts! (> claim-amount u0) err-invalid-data)
    (map-set insurance-claims
      { claim-id: new-claim-id }
      {
        pet-owner: tx-sender,
        pet-id: pet-id,
        claim-type: claim-type,
        provider: provider,
        policy-number: policy-number,
        claim-amount: claim-amount,
        claim-date: stacks-block-height,
        status: "pending",
        diagnosis-code: diagnosis-code,
        treatment-description: treatment-description,
        submitted-at: stacks-block-height
      }
    )
    (var-set claim-id-nonce new-claim-id)
    (ok new-claim-id)
  )
)

;; Update claim status
(define-public (update-claim-status (claim-id uint) (new-status (string-ascii 20)))
  (let
    (
      (claim (unwrap! (map-get? insurance-claims { claim-id: claim-id }) err-not-found))
    )
    (asserts! (is-eq (get pet-owner claim) tx-sender) err-not-authorized)
    (map-set insurance-claims
      { claim-id: claim-id }
      (merge claim { status: new-status })
    )
    (ok true)
  )
)

;; Create prescription record
(define-public (create-prescription (pet-id uint) (medication-name (string-ascii 50)) 
                                  (dosage (string-ascii 30)) (quantity uint)
                                  (refills-authorized uint) (prescribing-vet (string-ascii 100))
                                  (pharmacy (string-ascii 100)) (expiration-date uint))
  (let
    (
      (new-prescription-id (+ (var-get prescription-id-nonce) u1))
    )
    (asserts! (> quantity u0) err-invalid-data)
    (map-set prescriptions
      { prescription-id: new-prescription-id }
      {
        pet-owner: tx-sender,
        pet-id: pet-id,
        medication-name: medication-name,
        dosage: dosage,
        quantity: quantity,
        refills-authorized: refills-authorized,
        refills-used: u0,
        prescribing-vet: prescribing-vet,
        pharmacy: pharmacy,
        prescribed-date: stacks-block-height,
        expiration-date: expiration-date,
        status: "active"
      }
    )
    (var-set prescription-id-nonce new-prescription-id)
    (ok new-prescription-id)
  )
)

;; Process prescription refill
(define-public (process-refill (prescription-id uint))
  (let
    (
      (prescription (unwrap! (map-get? prescriptions { prescription-id: prescription-id }) err-not-found))
      (refills-used (get refills-used prescription))
      (refills-authorized (get refills-authorized prescription))
    )
    (asserts! (is-eq (get pet-owner prescription) tx-sender) err-not-authorized)
    (asserts! (< refills-used refills-authorized) err-invalid-data)
    (map-set prescriptions
      { prescription-id: prescription-id }
      (merge prescription { refills-used: (+ refills-used u1) })
    )
    (ok true)
  )
)

;; Create lost pet alert
(define-public (create-lost-pet-alert (pet-id uint) (last-seen-location (string-ascii 200))
                                     (last-seen-date uint) (description (string-ascii 300))
                                     (medical-needs (string-ascii 200)) (contact-info (string-ascii 100)))
  (let
    (
      (new-alert-id (+ (var-get alert-id-nonce) u1))
    )
    (map-set lost-pet-alerts
      { alert-id: new-alert-id }
      {
        pet-owner: tx-sender,
        pet-id: pet-id,
        last-seen-location: last-seen-location,
        last-seen-date: last-seen-date,
        description: description,
        medical-needs: medical-needs,
        contact-info: contact-info,
        status: "active",
        created-at: stacks-block-height
      }
    )
    (var-set alert-id-nonce new-alert-id)
    (ok new-alert-id)
  )
)

;; Resolve lost pet alert
(define-public (resolve-lost-pet-alert (alert-id uint))
  (let
    (
      (alert (unwrap! (map-get? lost-pet-alerts { alert-id: alert-id }) err-not-found))
    )
    (asserts! (is-eq (get pet-owner alert) tx-sender) err-not-authorized)
    (map-set lost-pet-alerts
      { alert-id: alert-id }
      (merge alert { status: "resolved" })
    )
    (ok true)
  )
)

;; Cancel appointment
(define-public (cancel-appointment (appointment-id uint))
  (let
    (
      (appointment (unwrap! (map-get? appointments { appointment-id: appointment-id }) err-not-found))
    )
    (asserts! (is-eq (get pet-owner appointment) tx-sender) err-not-authorized)
    (map-set appointments
      { appointment-id: appointment-id }
      (merge appointment { status: "cancelled" })
    )
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-appointment (appointment-id uint))
  (map-get? appointments { appointment-id: appointment-id })
)

(define-read-only (get-clinic (clinic-id uint))
  (map-get? clinics { clinic-id: clinic-id })
)

(define-read-only (get-insurance-claim (claim-id uint))
  (map-get? insurance-claims { claim-id: claim-id })
)

(define-read-only (get-prescription (prescription-id uint))
  (map-get? prescriptions { prescription-id: prescription-id })
)

(define-read-only (get-lost-pet-alert (alert-id uint))
  (map-get? lost-pet-alerts { alert-id: alert-id })
)

(define-read-only (get-appointment-count)
  (var-get appointment-id-nonce)
)

(define-read-only (get-claim-count)
  (var-get claim-id-nonce)
)

(define-read-only (get-prescription-count)
  (var-get prescription-id-nonce)
)

(define-read-only (get-clinic-count)
  (var-get clinic-id-nonce)
)

(define-read-only (get-alert-count)
  (var-get alert-id-nonce)
)

;; title: care-coordinator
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

