;; Veterinary Referral Coordinator Contract
;; Coordinates specialist referrals, medical record transfers, consultations, and treatment outcomes

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-invalid-urgency (err u105))
(define-constant err-invalid-specialty (err u106))
(define-constant err-not-specialist (err u107))
(define-constant err-not-gp (err u108))
(define-constant err-record-not-shared (err u109))

;; Practitioner types
(define-constant practitioner-type-gp u1)
(define-constant practitioner-type-specialist u2)

;; Specialty types
(define-constant specialty-cardiology u1)
(define-constant specialty-oncology u2)
(define-constant specialty-orthopedic u3)
(define-constant specialty-neurology u4)
(define-constant specialty-dermatology u5)
(define-constant specialty-ophthalmology u6)
(define-constant specialty-internal-medicine u7)
(define-constant specialty-emergency u8)
(define-constant specialty-dentistry u9)
(define-constant specialty-behavior u10)

;; Referral status
(define-constant status-pending u1)
(define-constant status-assigned u2)
(define-constant status-scheduled u3)
(define-constant status-in-progress u4)
(define-constant status-completed u5)
(define-constant status-cancelled u6)

;; Urgency levels
(define-constant urgency-routine u1)
(define-constant urgency-urgent u2)
(define-constant urgency-emergency u3)

;; Consultation types
(define-constant consultation-in-person u1)
(define-constant consultation-telemedicine u2)
(define-constant consultation-hybrid u3)

;; Data Variables
(define-data-var practitioner-id-nonce uint u0)
(define-data-var patient-id-nonce uint u0)
(define-data-var referral-id-nonce uint u0)
(define-data-var consultation-id-nonce uint u0)
(define-data-var outcome-id-nonce uint u0)
(define-data-var total-practitioners uint u0)
(define-data-var total-patients uint u0)
(define-data-var total-referrals uint u0)
(define-data-var total-completed-referrals uint u0)

;; Data Maps

;; Practitioner profiles
(define-map practitioners
  { practitioner-id: uint }
  {
    practitioner-type: uint,
    name: (string-ascii 100),
    clinic-name: (string-ascii 100),
    license-number: (string-ascii 50),
    specialty: uint,
    registered-at: uint,
    is-active: bool,
    total-referrals: uint,
    successful-outcomes: uint
  }
)

;; Animal patient records
(define-map patients
  { patient-id: uint }
  {
    patient-name: (string-ascii 50),
    species: (string-ascii 30),
    breed: (string-ascii 50),
    age-years: uint,
    weight-kg: uint,
    primary-vet: uint,
    owner-contact: (string-ascii 100),
    registered-at: uint,
    medical-history: (string-ascii 500)
  }
)

;; Referrals
(define-map referrals
  { referral-id: uint }
  {
    patient-id: uint,
    referring-gp: uint,
    assigned-specialist: (optional uint),
    specialty-needed: uint,
    urgency-level: uint,
    reason: (string-ascii 500),
    status: uint,
    created-at: uint,
    assigned-at: (optional uint),
    completed-at: (optional uint)
  }
)

;; Medical record sharing authorization
(define-map record-shares
  { referral-id: uint, practitioner-id: uint }
  {
    shared-at: uint,
    shared-by: uint,
    access-granted: bool
  }
)

;; Consultations
(define-map consultations
  { consultation-id: uint }
  {
    referral-id: uint,
    patient-id: uint,
    specialist-id: uint,
    scheduled-date: uint,
    consultation-type: uint,
    location-notes: (string-ascii 200),
    completed: bool,
    findings: (optional (string-ascii 1000))
  }
)

;; Treatment outcomes
(define-map outcomes
  { outcome-id: uint }
  {
    referral-id: uint,
    patient-id: uint,
    diagnosis: (string-ascii 500),
    treatment-provided: (string-ascii 500),
    outcome-status: (string-ascii 200),
    follow-up-required: bool,
    follow-up-notes: (string-ascii 500),
    recorded-by: uint,
    recorded-at: uint
  }
)

;; Specialist findings communication
(define-map specialist-findings
  { referral-id: uint }
  {
    specialist-id: uint,
    findings-summary: (string-ascii 1000),
    recommendations: (string-ascii 1000),
    treatment-plan: (string-ascii 1000),
    communicated-at: uint,
    acknowledged-by-gp: bool
  }
)

;; Practitioner lookup by license
(define-map license-to-practitioner
  { license-number: (string-ascii 50) }
  { practitioner-id: uint }
)

;; Patient lookup by owner contact
(define-map owner-to-patients
  { owner-contact: (string-ascii 100), patient-name: (string-ascii 50) }
  { patient-id: uint }
)

;; Referrals by specialist
(define-map specialist-referrals
  { specialist-id: uint, referral-id: uint }
  { assigned: bool }
)

;; Read-only functions

(define-read-only (get-practitioner (practitioner-id uint))
  (map-get? practitioners { practitioner-id: practitioner-id })
)

(define-read-only (get-patient (patient-id uint))
  (map-get? patients { patient-id: patient-id })
)

(define-read-only (get-referral (referral-id uint))
  (map-get? referrals { referral-id: referral-id })
)

(define-read-only (get-consultation (consultation-id uint))
  (map-get? consultations { consultation-id: consultation-id })
)

(define-read-only (get-outcome (outcome-id uint))
  (map-get? outcomes { outcome-id: outcome-id })
)

(define-read-only (get-specialist-findings (referral-id uint))
  (map-get? specialist-findings { referral-id: referral-id })
)

(define-read-only (get-practitioner-by-license (license-number (string-ascii 50)))
  (match (map-get? license-to-practitioner { license-number: license-number })
    lookup (map-get? practitioners { practitioner-id: (get practitioner-id lookup) })
    none
  )
)

(define-read-only (has-record-access (referral-id uint) (practitioner-id uint))
  (default-to false
    (get access-granted
      (map-get? record-shares { referral-id: referral-id, practitioner-id: practitioner-id })
    )
  )
)

(define-read-only (is-specialist (practitioner-id uint))
  (match (map-get? practitioners { practitioner-id: practitioner-id })
    practitioner (is-eq (get practitioner-type practitioner) practitioner-type-specialist)
    false
  )
)

(define-read-only (is-gp (practitioner-id uint))
  (match (map-get? practitioners { practitioner-id: practitioner-id })
    practitioner (is-eq (get practitioner-type practitioner) practitioner-type-gp)
    false
  )
)

(define-read-only (get-total-practitioners)
  (var-get total-practitioners)
)

(define-read-only (get-total-patients)
  (var-get total-patients)
)

(define-read-only (get-total-referrals)
  (var-get total-referrals)
)

(define-read-only (get-total-completed-referrals)
  (var-get total-completed-referrals)
)

;; Private functions

(define-private (is-valid-specialty (specialty uint))
  (and (>= specialty u1) (<= specialty u10))
)

(define-private (is-valid-status (status uint))
  (and (>= status u1) (<= status u6))
)

(define-private (is-valid-urgency (urgency uint))
  (and (>= urgency u1) (<= urgency u3))
)

(define-private (is-valid-consultation-type (consult-type uint))
  (and (>= consult-type u1) (<= consult-type u3))
)

;; Public functions

;; Practitioner registration

(define-public (register-gp 
  (name (string-ascii 100))
  (clinic-name (string-ascii 100))
  (license-number (string-ascii 50)))
  (let
    (
      (new-practitioner-id (+ (var-get practitioner-id-nonce) u1))
    )
    (asserts! (is-none (map-get? license-to-practitioner { license-number: license-number })) err-already-exists)
    
    (map-set practitioners
      { practitioner-id: new-practitioner-id }
      {
        practitioner-type: practitioner-type-gp,
        name: name,
        clinic-name: clinic-name,
        license-number: license-number,
        specialty: u0,
        registered-at: stacks-block-height,
        is-active: true,
        total-referrals: u0,
        successful-outcomes: u0
      }
    )
    
    (map-set license-to-practitioner
      { license-number: license-number }
      { practitioner-id: new-practitioner-id }
    )
    
    (var-set practitioner-id-nonce new-practitioner-id)
    (var-set total-practitioners (+ (var-get total-practitioners) u1))
    
    (ok new-practitioner-id)
  )
)

(define-public (register-specialist
  (name (string-ascii 100))
  (clinic-name (string-ascii 100))
  (license-number (string-ascii 50))
  (specialty uint))
  (let
    (
      (new-practitioner-id (+ (var-get practitioner-id-nonce) u1))
    )
    (asserts! (is-none (map-get? license-to-practitioner { license-number: license-number })) err-already-exists)
    (asserts! (is-valid-specialty specialty) err-invalid-specialty)
    
    (map-set practitioners
      { practitioner-id: new-practitioner-id }
      {
        practitioner-type: practitioner-type-specialist,
        name: name,
        clinic-name: clinic-name,
        license-number: license-number,
        specialty: specialty,
        registered-at: stacks-block-height,
        is-active: true,
        total-referrals: u0,
        successful-outcomes: u0
      }
    )
    
    (map-set license-to-practitioner
      { license-number: license-number }
      { practitioner-id: new-practitioner-id }
    )
    
    (var-set practitioner-id-nonce new-practitioner-id)
    (var-set total-practitioners (+ (var-get total-practitioners) u1))
    
    (ok new-practitioner-id)
  )
)

;; Patient registration

(define-public (register-patient
  (patient-name (string-ascii 50))
  (species (string-ascii 30))
  (breed (string-ascii 50))
  (age-years uint)
  (weight-kg uint)
  (owner-contact (string-ascii 100))
  (medical-history (string-ascii 500)))
  (let
    (
      (new-patient-id (+ (var-get patient-id-nonce) u1))
      (gp-lookup (map-get? practitioners { practitioner-id: (unwrap! (get-practitioner-id-from-sender) err-unauthorized) }))
    )
    (asserts! (is-some gp-lookup) err-unauthorized)
    
    (map-set patients
      { patient-id: new-patient-id }
      {
        patient-name: patient-name,
        species: species,
        breed: breed,
        age-years: age-years,
        weight-kg: weight-kg,
        primary-vet: (unwrap! (get-practitioner-id-from-sender) err-unauthorized),
        owner-contact: owner-contact,
        registered-at: stacks-block-height,
        medical-history: medical-history
      }
    )
    
    (map-set owner-to-patients
      { owner-contact: owner-contact, patient-name: patient-name }
      { patient-id: new-patient-id }
    )
    
    (var-set patient-id-nonce new-patient-id)
    (var-set total-patients (+ (var-get total-patients) u1))
    
    (ok new-patient-id)
  )
)

;; Helper to get practitioner ID from sender (simplified - in production would use more robust mapping)
(define-private (get-practitioner-id-from-sender)
  (ok u1) ;; Simplified - would lookup based on tx-sender
)

;; Referral creation

(define-public (create-referral
  (patient-id uint)
  (specialty-needed uint)
  (urgency-level uint)
  (reason (string-ascii 500)))
  (let
    (
      (new-referral-id (+ (var-get referral-id-nonce) u1))
      (patient (unwrap! (map-get? patients { patient-id: patient-id }) err-not-found))
      (gp-id (unwrap! (get-practitioner-id-from-sender) err-unauthorized))
    )
    (asserts! (is-valid-specialty specialty-needed) err-invalid-specialty)
    (asserts! (is-valid-urgency urgency-level) err-invalid-urgency)
    (asserts! (is-gp gp-id) err-not-gp)
    
    (map-set referrals
      { referral-id: new-referral-id }
      {
        patient-id: patient-id,
        referring-gp: gp-id,
        assigned-specialist: none,
        specialty-needed: specialty-needed,
        urgency-level: urgency-level,
        reason: reason,
        status: status-pending,
        created-at: stacks-block-height,
        assigned-at: none,
        completed-at: none
      }
    )
    
    (var-set referral-id-nonce new-referral-id)
    (var-set total-referrals (+ (var-get total-referrals) u1))
    
    (ok new-referral-id)
  )
)

;; Specialist accepts referral

(define-public (accept-referral (referral-id uint))
  (let
    (
      (referral (unwrap! (map-get? referrals { referral-id: referral-id }) err-not-found))
      (specialist-id (unwrap! (get-practitioner-id-from-sender) err-unauthorized))
      (specialist (unwrap! (map-get? practitioners { practitioner-id: specialist-id }) err-not-found))
    )
    (asserts! (is-specialist specialist-id) err-not-specialist)
    (asserts! (is-eq (get specialty specialist) (get specialty-needed referral)) err-invalid-specialty)
    (asserts! (is-eq (get status referral) status-pending) err-invalid-status)
    
    (map-set referrals
      { referral-id: referral-id }
      (merge referral {
        assigned-specialist: (some specialist-id),
        status: status-assigned,
        assigned-at: (some stacks-block-height)
      })
    )
    
    (map-set specialist-referrals
      { specialist-id: specialist-id, referral-id: referral-id }
      { assigned: true }
    )
    
    ;; Grant specialist access to medical records
    (map-set record-shares
      { referral-id: referral-id, practitioner-id: specialist-id }
      {
        shared-at: stacks-block-height,
        shared-by: (get referring-gp referral),
        access-granted: true
      }
    )
    
    (ok true)
  )
)

;; Schedule consultation

(define-public (schedule-consultation
  (referral-id uint)
  (scheduled-date uint)
  (consultation-type uint)
  (location-notes (string-ascii 200)))
  (let
    (
      (new-consultation-id (+ (var-get consultation-id-nonce) u1))
      (referral (unwrap! (map-get? referrals { referral-id: referral-id }) err-not-found))
      (specialist-id (unwrap! (get assigned-specialist referral) err-not-found))
      (caller-id (unwrap! (get-practitioner-id-from-sender) err-unauthorized))
    )
    (asserts! (or (is-eq caller-id specialist-id) (is-eq caller-id (get referring-gp referral))) err-unauthorized)
    (asserts! (is-valid-consultation-type consultation-type) err-invalid-status)
    
    (map-set consultations
      { consultation-id: new-consultation-id }
      {
        referral-id: referral-id,
        patient-id: (get patient-id referral),
        specialist-id: specialist-id,
        scheduled-date: scheduled-date,
        consultation-type: consultation-type,
        location-notes: location-notes,
        completed: false,
        findings: none
      }
    )
    
    (map-set referrals
      { referral-id: referral-id }
      (merge referral { status: status-scheduled })
    )
    
    (var-set consultation-id-nonce new-consultation-id)
    
    (ok new-consultation-id)
  )
)

;; Record consultation findings

(define-public (record-consultation-findings
  (consultation-id uint)
  (findings (string-ascii 1000)))
  (let
    (
      (consultation (unwrap! (map-get? consultations { consultation-id: consultation-id }) err-not-found))
      (specialist-id (unwrap! (get-practitioner-id-from-sender) err-unauthorized))
    )
    (asserts! (is-eq specialist-id (get specialist-id consultation)) err-unauthorized)
    
    (ok (map-set consultations
      { consultation-id: consultation-id }
      (merge consultation {
        completed: true,
        findings: (some findings)
      })
    ))
  )
)

;; Submit specialist findings to GP

(define-public (submit-findings-to-gp
  (referral-id uint)
  (findings-summary (string-ascii 1000))
  (recommendations (string-ascii 1000))
  (treatment-plan (string-ascii 1000)))
  (let
    (
      (referral (unwrap! (map-get? referrals { referral-id: referral-id }) err-not-found))
      (specialist-id (unwrap! (get-practitioner-id-from-sender) err-unauthorized))
    )
    (asserts! (is-eq (some specialist-id) (get assigned-specialist referral)) err-unauthorized)
    
    (map-set specialist-findings
      { referral-id: referral-id }
      {
        specialist-id: specialist-id,
        findings-summary: findings-summary,
        recommendations: recommendations,
        treatment-plan: treatment-plan,
        communicated-at: stacks-block-height,
        acknowledged-by-gp: false
      }
    )
    
    (ok (map-set referrals
      { referral-id: referral-id }
      (merge referral { status: status-in-progress })
    ))
  )
)

;; GP acknowledges findings

(define-public (acknowledge-findings (referral-id uint))
  (let
    (
      (referral (unwrap! (map-get? referrals { referral-id: referral-id }) err-not-found))
      (findings (unwrap! (map-get? specialist-findings { referral-id: referral-id }) err-not-found))
      (gp-id (unwrap! (get-practitioner-id-from-sender) err-unauthorized))
    )
    (asserts! (is-eq gp-id (get referring-gp referral)) err-unauthorized)
    
    (ok (map-set specialist-findings
      { referral-id: referral-id }
      (merge findings { acknowledged-by-gp: true })
    ))
  )
)

;; Record treatment outcome

(define-public (record-outcome
  (referral-id uint)
  (diagnosis (string-ascii 500))
  (treatment-provided (string-ascii 500))
  (outcome-status (string-ascii 200))
  (follow-up-required bool)
  (follow-up-notes (string-ascii 500)))
  (let
    (
      (new-outcome-id (+ (var-get outcome-id-nonce) u1))
      (referral (unwrap! (map-get? referrals { referral-id: referral-id }) err-not-found))
      (specialist-id (unwrap! (get assigned-specialist referral) err-not-found))
      (caller-id (unwrap! (get-practitioner-id-from-sender) err-unauthorized))
    )
    (asserts! (is-eq caller-id specialist-id) err-unauthorized)
    
    (map-set outcomes
      { outcome-id: new-outcome-id }
      {
        referral-id: referral-id,
        patient-id: (get patient-id referral),
        diagnosis: diagnosis,
        treatment-provided: treatment-provided,
        outcome-status: outcome-status,
        follow-up-required: follow-up-required,
        follow-up-notes: follow-up-notes,
        recorded-by: specialist-id,
        recorded-at: stacks-block-height
      }
    )
    
    (map-set referrals
      { referral-id: referral-id }
      (merge referral {
        status: status-completed,
        completed-at: (some stacks-block-height)
      })
    )
    
    (var-set outcome-id-nonce new-outcome-id)
    (var-set total-completed-referrals (+ (var-get total-completed-referrals) u1))
    
    (ok new-outcome-id)
  )
)

;; Cancel referral

(define-public (cancel-referral (referral-id uint) (reason (string-ascii 500)))
  (let
    (
      (referral (unwrap! (map-get? referrals { referral-id: referral-id }) err-not-found))
      (caller-id (unwrap! (get-practitioner-id-from-sender) err-unauthorized))
    )
    (asserts! (is-eq caller-id (get referring-gp referral)) err-unauthorized)
    (asserts! (not (is-eq (get status referral) status-completed)) err-invalid-status)
    
    (ok (map-set referrals
      { referral-id: referral-id }
      (merge referral { status: status-cancelled })
    ))
  )
)

;; Deactivate practitioner

(define-public (deactivate-practitioner (practitioner-id uint))
  (let
    (
      (practitioner (unwrap! (map-get? practitioners { practitioner-id: practitioner-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (ok (map-set practitioners
      { practitioner-id: practitioner-id }
      (merge practitioner { is-active: false })
    ))
  )
)

;; title: veterinary-referral-coordinator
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

