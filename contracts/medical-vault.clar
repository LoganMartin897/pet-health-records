;; Medical Vault Contract
;; Manages pet health records, vaccinations, medications, and medical history

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-pet-not-found (err u102))
(define-constant err-record-not-found (err u103))
(define-constant err-invalid-data (err u104))
(define-constant err-access-denied (err u105))

;; Data Variables
(define-data-var pet-id-nonce uint u0)
(define-data-var record-id-nonce uint u0)
(define-data-var medication-id-nonce uint u0)
(define-data-var vaccination-id-nonce uint u0)

;; Data Maps
(define-map pets
  { pet-id: uint }
  {
    owner: principal,
    name: (string-ascii 50),
    species: (string-ascii 20),
    breed: (string-ascii 50),
    birth-date: uint,
    weight: uint,
    microchip-id: (string-ascii 30),
    created-at: uint,
    active: bool
  }
)

(define-map medical-records
  { record-id: uint }
  {
    pet-id: uint,
    record-type: (string-ascii 30),
    description: (string-ascii 200),
    veterinarian: (string-ascii 100),
    clinic: (string-ascii 100),
    diagnosis: (string-ascii 200),
    treatment: (string-ascii 200),
    timestamp: uint,
    created-by: principal
  }
)

(define-map vaccinations
  { vaccination-id: uint }
  {
    pet-id: uint,
    vaccine-name: (string-ascii 50),
    vaccine-type: (string-ascii 30),
    administered-date: uint,
    next-due-date: uint,
    veterinarian: (string-ascii 100),
    batch-number: (string-ascii 30),
    notes: (string-ascii 200)
  }
)

(define-map medications
  { medication-id: uint }
  {
    pet-id: uint,
    medication-name: (string-ascii 50),
    dosage: (string-ascii 30),
    frequency: (string-ascii 50),
    start-date: uint,
    end-date: uint,
    prescribing-vet: (string-ascii 100),
    refills-remaining: uint,
    active: bool
  }
)

(define-map access-permissions
  { pet-id: uint, viewer: principal }
  { can-view: bool, granted-at: uint, granted-by: principal }
)

(define-map emergency-contacts
  { pet-id: uint, contact: principal }
  { relationship: (string-ascii 50), granted-at: uint }
)

(define-map pet-observations
  { pet-id: uint, observation-id: uint }
  {
    observation-type: (string-ascii 30),
    details: (string-ascii 200),
    recorded-at: uint,
    recorded-by: principal
  }
)

;; Private Functions
(define-private (is-pet-owner (pet-id uint) (caller principal))
  (match (map-get? pets { pet-id: pet-id })
    pet (is-eq (get owner pet) caller)
    false
  )
)

(define-private (has-access (pet-id uint) (caller principal))
  (or
    (is-pet-owner pet-id caller)
    (default-to false (get can-view (map-get? access-permissions { pet-id: pet-id, viewer: caller })))
  )
)

;; Public Functions

;; Register a new pet
(define-public (register-pet (name (string-ascii 50)) (species (string-ascii 20)) (breed (string-ascii 50)) 
                            (birth-date uint) (weight uint) (microchip-id (string-ascii 30)))
  (let
    (
      (new-pet-id (+ (var-get pet-id-nonce) u1))
    )
    (asserts! (> (len name) u0) err-invalid-data)
    (asserts! (> (len species) u0) err-invalid-data)
    (map-set pets
      { pet-id: new-pet-id }
      {
        owner: tx-sender,
        name: name,
        species: species,
        breed: breed,
        birth-date: birth-date,
        weight: weight,
        microchip-id: microchip-id,
        created-at: stacks-block-height,
        active: true
      }
    )
    (var-set pet-id-nonce new-pet-id)
    (ok new-pet-id)
  )
)

;; Add medical record
(define-public (add-medical-record (pet-id uint) (record-type (string-ascii 30)) (description (string-ascii 200))
                                  (veterinarian (string-ascii 100)) (clinic (string-ascii 100))
                                  (diagnosis (string-ascii 200)) (treatment (string-ascii 200)))
  (let
    (
      (new-record-id (+ (var-get record-id-nonce) u1))
    )
    (asserts! (is-some (map-get? pets { pet-id: pet-id })) err-pet-not-found)
    (asserts! (is-pet-owner pet-id tx-sender) err-not-authorized)
    (map-set medical-records
      { record-id: new-record-id }
      {
        pet-id: pet-id,
        record-type: record-type,
        description: description,
        veterinarian: veterinarian,
        clinic: clinic,
        diagnosis: diagnosis,
        treatment: treatment,
        timestamp: stacks-block-height,
        created-by: tx-sender
      }
    )
    (var-set record-id-nonce new-record-id)
    (ok new-record-id)
  )
)

;; Add vaccination record
(define-public (add-vaccination (pet-id uint) (vaccine-name (string-ascii 50)) (vaccine-type (string-ascii 30))
                               (administered-date uint) (next-due-date uint) (veterinarian (string-ascii 100))
                               (batch-number (string-ascii 30)) (notes (string-ascii 200)))
  (let
    (
      (new-vaccination-id (+ (var-get vaccination-id-nonce) u1))
    )
    (asserts! (is-some (map-get? pets { pet-id: pet-id })) err-pet-not-found)
    (asserts! (is-pet-owner pet-id tx-sender) err-not-authorized)
    (map-set vaccinations
      { vaccination-id: new-vaccination-id }
      {
        pet-id: pet-id,
        vaccine-name: vaccine-name,
        vaccine-type: vaccine-type,
        administered-date: administered-date,
        next-due-date: next-due-date,
        veterinarian: veterinarian,
        batch-number: batch-number,
        notes: notes
      }
    )
    (var-set vaccination-id-nonce new-vaccination-id)
    (ok new-vaccination-id)
  )
)

;; Add medication
(define-public (add-medication (pet-id uint) (medication-name (string-ascii 50)) (dosage (string-ascii 30))
                              (frequency (string-ascii 50)) (start-date uint) (end-date uint)
                              (prescribing-vet (string-ascii 100)) (refills-remaining uint))
  (let
    (
      (new-medication-id (+ (var-get medication-id-nonce) u1))
    )
    (asserts! (is-some (map-get? pets { pet-id: pet-id })) err-pet-not-found)
    (asserts! (is-pet-owner pet-id tx-sender) err-not-authorized)
    (map-set medications
      { medication-id: new-medication-id }
      {
        pet-id: pet-id,
        medication-name: medication-name,
        dosage: dosage,
        frequency: frequency,
        start-date: start-date,
        end-date: end-date,
        prescribing-vet: prescribing-vet,
        refills-remaining: refills-remaining,
        active: true
      }
    )
    (var-set medication-id-nonce new-medication-id)
    (ok new-medication-id)
  )
)

;; Grant access to viewer
(define-public (grant-access (pet-id uint) (viewer principal))
  (begin
    (asserts! (is-some (map-get? pets { pet-id: pet-id })) err-pet-not-found)
    (asserts! (is-pet-owner pet-id tx-sender) err-not-authorized)
    (map-set access-permissions
      { pet-id: pet-id, viewer: viewer }
      { can-view: true, granted-at: stacks-block-height, granted-by: tx-sender }
    )
    (ok true)
  )
)

;; Revoke access from viewer
(define-public (revoke-access (pet-id uint) (viewer principal))
  (begin
    (asserts! (is-some (map-get? pets { pet-id: pet-id })) err-pet-not-found)
    (asserts! (is-pet-owner pet-id tx-sender) err-not-authorized)
    (map-delete access-permissions { pet-id: pet-id, viewer: viewer })
    (ok true)
  )
)

;; Add emergency contact
(define-public (add-emergency-contact (pet-id uint) (contact principal) (relationship (string-ascii 50)))
  (begin
    (asserts! (is-some (map-get? pets { pet-id: pet-id })) err-pet-not-found)
    (asserts! (is-pet-owner pet-id tx-sender) err-not-authorized)
    (map-set emergency-contacts
      { pet-id: pet-id, contact: contact }
      { relationship: relationship, granted-at: stacks-block-height }
    )
    (ok true)
  )
)

;; Update pet weight
(define-public (update-pet-weight (pet-id uint) (new-weight uint))
  (let
    (
      (pet (unwrap! (map-get? pets { pet-id: pet-id }) err-pet-not-found))
    )
    (asserts! (is-pet-owner pet-id tx-sender) err-not-authorized)
    (map-set pets
      { pet-id: pet-id }
      (merge pet { weight: new-weight })
    )
    (ok true)
  )
)

;; Deactivate medication
(define-public (deactivate-medication (medication-id uint))
  (let
    (
      (medication (unwrap! (map-get? medications { medication-id: medication-id }) err-record-not-found))
    )
    (asserts! (is-pet-owner (get pet-id medication) tx-sender) err-not-authorized)
    (map-set medications
      { medication-id: medication-id }
      (merge medication { active: false })
    )
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-pet (pet-id uint))
  (map-get? pets { pet-id: pet-id })
)

(define-read-only (get-medical-record (record-id uint))
  (map-get? medical-records { record-id: record-id })
)

(define-read-only (get-vaccination (vaccination-id uint))
  (map-get? vaccinations { vaccination-id: vaccination-id })
)

(define-read-only (get-medication (medication-id uint))
  (map-get? medications { medication-id: medication-id })
)

(define-read-only (check-access (pet-id uint) (viewer principal))
  (has-access pet-id viewer)
)

(define-read-only (get-pet-count)
  (var-get pet-id-nonce)
)

(define-read-only (get-record-count)
  (var-get record-id-nonce)
)

(define-read-only (get-medication-count)
  (var-get medication-id-nonce)
)

(define-read-only (get-vaccination-count)
  (var-get vaccination-id-nonce)
)

;; title: medical-vault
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

