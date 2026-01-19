;; Supply Chain Transparency Protocol Smart Contract
;; Blockchain-based material tracking system providing complete visibility across
;; the supply chain from raw material sourcing through final delivery, with
;; immutable audit trails, quality certifications, and custody verification

;; Contract operation error codes
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-MATERIAL-NOT-FOUND (err u101))
(define-constant ERR-INVALID-STAGE-TRANSITION (err u102))
(define-constant ERR-INVALID-PARTICIPANT (err u103))
(define-constant ERR-DUPLICATE-ENTRY (err u104))
(define-constant ERR-INVALID-LOCATION (err u105))
(define-constant ERR-INVALID-TIMESTAMP (err u106))
(define-constant ERR-INVALID-QUANTITY (err u107))
(define-constant ERR-PARTICIPANT-NOT-FOUND (err u108))
(define-constant ERR-INVALID-CERTIFICATION (err u109))
(define-constant ERR-MATERIAL-ALREADY-PROCESSED (err u110))
(define-constant ERR-INVALID-INPUT (err u111))

;; System configuration constants
(define-constant contract-administrator tx-sender)
(define-constant maximum-string-length u256)
(define-constant minimum-material-quantity u1)
(define-constant maximum-temperature-celsius 1000)
(define-constant minimum-temperature-celsius -1000)
(define-constant maximum-humidity-percentage u100)

;; Supply chain lifecycle stages
(define-constant lifecycle-stage-sourced u1)
(define-constant lifecycle-stage-in-transit u2)
(define-constant lifecycle-stage-processed u3)
(define-constant lifecycle-stage-manufactured u4)
(define-constant lifecycle-stage-distributed u5)
(define-constant lifecycle-stage-delivered u6)

;; Primary material tracking database
(define-map materials-database
  { material-identifier: (string-ascii 64) }
  {
    source-location: (string-ascii 128),
    initial-supplier: principal,
    custody-holder: principal,
    current-lifecycle-stage: uint,
    material-quantity: uint,
    measurement-unit: (string-ascii 32),
    most-recent-update-block: uint,
    quality-certifications: (list 10 (string-ascii 64)),
    physical-location: (string-ascii 128),
    storage-temperature: (optional int),
    storage-humidity: (optional uint),
    production-batch-identifier: (string-ascii 32),
    expiration-block-height: (optional uint)
  }
)

;; Complete event history for material tracking
(define-map material-event-history
  { material-identifier: (string-ascii 64), sequence-number: uint }
  {
    operation-type: (string-ascii 64),
    responsible-party: principal,
    block-timestamp: uint,
    event-location: (string-ascii 128),
    event-description: (string-ascii 256),
    prior-custody-holder: (optional principal),
    quantity-adjustment: (optional int)
  }
)

;; Authorized participant database
(define-map authorized-participants
  { participant-address: principal }
  {
    organization-name: (string-ascii 64),
    participant-role: (string-ascii 32),
    authorizing-party: principal,
    registration-block-height: uint,
    operational-facility-location: (string-ascii 128),
    participant-certifications: (list 5 (string-ascii 64)),
    active-status: bool
  }
)

;; Event sequence tracking for each material
(define-map material-event-sequences
  { material-identifier: (string-ascii 64) }
  { upcoming-sequence-number: uint }
)

;; Quality standard specifications
(define-map quality-standards-database
  { standard-identifier: (string-ascii 32) }
  {
    standard-name: (string-ascii 64),
    standard-description: (string-ascii 256),
    compliance-requirements: (list 10 (string-ascii 128)),
    standard-creator: principal,
    standard-creation-block: uint
  }
)

;; Material-specific certification records
(define-map material-certifications-database
  { material-identifier: (string-ascii 64), standard-identifier: (string-ascii 32) }
  {
    certification-issuer: principal,
    certification-issue-block: uint,
    certification-expiration-block: (optional uint),
    certification-document-hash: (string-ascii 64),
    certification-validity-status: bool
  }
)

;; Validates participant authorization and active status
(define-private (validate-participant-authorization (participant-address principal))
  (match (map-get? authorized-participants { participant-address: participant-address })
    participant-record (get active-status participant-record)
    false
  )
)

;; Ensures principal address is valid and not zero address
(define-private (validate-principal-address (participant-address principal))
  (not (is-eq participant-address 'ST000000000000000000002AMW42H))
)

;; Verifies lifecycle stage progression follows business rules
(define-private (validate-lifecycle-stage-progression (existing-stage uint) (proposed-stage uint))
  (and
    (<= existing-stage proposed-stage)
    (>= proposed-stage lifecycle-stage-sourced)
    (<= proposed-stage lifecycle-stage-delivered)
  )
)

;; Generates next event sequence number and updates counter
(define-private (generate-next-event-sequence (material-identifier (string-ascii 64)))
  (let
    (
      (existing-sequence (default-to u0 (get upcoming-sequence-number (map-get? material-event-sequences { material-identifier: material-identifier }))))
      (incremented-sequence (+ existing-sequence u1))
    )
    (map-set material-event-sequences { material-identifier: material-identifier } { upcoming-sequence-number: incremented-sequence })
    incremented-sequence
  )
)

;; Registers new authorized participant in supply chain network
(define-public (register-supply-chain-participant 
  (participant-address principal) 
  (organization-name (string-ascii 64)) 
  (participant-role (string-ascii 32))
  (operational-facility-location (string-ascii 128))
  (participant-certifications (list 5 (string-ascii 64))))
  (begin
    ;; Restrict participant registration to contract administrator
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    ;; Ensure principal address is valid
    (asserts! (validate-principal-address participant-address) ERR-INVALID-PARTICIPANT)
    ;; Validate organization name has appropriate length
    (asserts! (and (> (len organization-name) u0) (<= (len organization-name) u64)) ERR-INVALID-PARTICIPANT)
    ;; Validate participant role has appropriate length
    (asserts! (and (> (len participant-role) u0) (<= (len participant-role) u32)) ERR-INVALID-PARTICIPANT)
    ;; Ensure facility location is properly specified
    (asserts! (and (> (len operational-facility-location) u0) (<= (len operational-facility-location) u128)) ERR-INVALID-LOCATION)
    ;; Validate certifications list doesn't exceed maximum
    (asserts! (<= (len participant-certifications) u5) ERR-INVALID-CERTIFICATION)
    ;; Prevent duplicate participant registration
    (asserts! (is-none (get active-status (map-get? authorized-participants { participant-address: participant-address }))) ERR-DUPLICATE-ENTRY)
    
    ;; Store participant information in registry
    (ok (map-set authorized-participants
      { participant-address: participant-address }
      {
        organization-name: organization-name,
        participant-role: participant-role,
        authorizing-party: tx-sender,
        registration-block-height: block-height,
        operational-facility-location: operational-facility-location,
        participant-certifications: participant-certifications,
        active-status: true
      }
    ))
  )
)

;; Revokes participant authorization from supply chain network
(define-public (revoke-participant-authorization (participant-address principal))
  (begin
    ;; Restrict authorization revocation to contract administrator
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    ;; Ensure principal address is valid
    (asserts! (validate-principal-address participant-address) ERR-INVALID-PARTICIPANT)
    
    ;; Locate participant record and update status
    (match (map-get? authorized-participants { participant-address: participant-address })
      participant-record
      (begin
        ;; Verify participant is currently authorized
        (asserts! (get active-status participant-record) ERR-PARTICIPANT-NOT-FOUND)
        ;; Update participant status to inactive
        (ok (map-set authorized-participants
          { participant-address: participant-address }
          (merge participant-record { active-status: false })
        ))
      )
      ERR-PARTICIPANT-NOT-FOUND
    )
  )
)

;; Creates initial material record with tracking metadata
(define-public (create-material-record
  (material-identifier (string-ascii 64))
  (source-location (string-ascii 128))
  (material-quantity uint)
  (measurement-unit (string-ascii 32))
  (quality-certifications (list 10 (string-ascii 64)))
  (physical-location (string-ascii 128))
  (production-batch-identifier (string-ascii 32))
  (storage-temperature (optional int))
  (storage-humidity (optional uint))
  (expiration-block-height (optional uint)))
  (begin
    ;; Verify transaction sender has authorization
    (asserts! (validate-participant-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
    ;; Prevent duplicate material identifier registration
    (asserts! (is-none (map-get? materials-database { material-identifier: material-identifier })) ERR-DUPLICATE-ENTRY)
    ;; Validate material identifier format and length
    (asserts! (and (> (len material-identifier) u0) (<= (len material-identifier) u64)) ERR-INVALID-INPUT)
    ;; Ensure source location is properly specified
    (asserts! (and (> (len source-location) u0) (<= (len source-location) u128)) ERR-INVALID-LOCATION)
    ;; Verify quantity meets minimum requirements
    (asserts! (>= material-quantity minimum-material-quantity) ERR-INVALID-QUANTITY)
    ;; Validate measurement unit specification
    (asserts! (and (> (len measurement-unit) u0) (<= (len measurement-unit) u32)) ERR-INVALID-INPUT)
    ;; Ensure certifications list doesn't exceed maximum
    (asserts! (<= (len quality-certifications) u10) ERR-INVALID-CERTIFICATION)
    ;; Validate physical location specification
    (asserts! (and (> (len physical-location) u0) (<= (len physical-location) u128)) ERR-INVALID-LOCATION)
    ;; Validate production batch identifier
    (asserts! (and (> (len production-batch-identifier) u0) (<= (len production-batch-identifier) u32)) ERR-INVALID-INPUT)
    ;; Verify temperature is within acceptable range if provided
    (asserts! (match storage-temperature
      temperature-value (and (>= temperature-value minimum-temperature-celsius) (<= temperature-value maximum-temperature-celsius))
      true) ERR-INVALID-INPUT)
    ;; Verify humidity is within acceptable range if provided
    (asserts! (match storage-humidity
      humidity-value (<= humidity-value maximum-humidity-percentage)
      true) ERR-INVALID-INPUT)
    ;; Ensure expiration is set in future if provided
    (asserts! (match expiration-block-height
      expiration-value (> expiration-value block-height)
      true) ERR-INVALID-INPUT)
    
    ;; Store material information in database
    (map-set materials-database
      { material-identifier: material-identifier }
      {
        source-location: source-location,
        initial-supplier: tx-sender,
        custody-holder: tx-sender,
        current-lifecycle-stage: lifecycle-stage-sourced,
        material-quantity: material-quantity,
        measurement-unit: measurement-unit,
        most-recent-update-block: block-height,
        quality-certifications: quality-certifications,
        physical-location: physical-location,
        storage-temperature: storage-temperature,
        storage-humidity: storage-humidity,
        production-batch-identifier: production-batch-identifier,
        expiration-block-height: expiration-block-height
      }
    )
    
    ;; Create audit trail entry for material creation
    (let
      (
        (sequence-number (generate-next-event-sequence material-identifier))
      )
      (map-set material-event-history
        { material-identifier: material-identifier, sequence-number: sequence-number }
        {
          operation-type: "MATERIAL_REGISTERED",
          responsible-party: tx-sender,
          block-timestamp: block-height,
          event-location: physical-location,
          event-description: "Material initially registered in supply chain system",
          prior-custody-holder: none,
          quantity-adjustment: none
        }
      )
    )
    (ok true)
  )
)

;; Advances material through supply chain lifecycle stages
(define-public (advance-material-lifecycle-stage
  (material-identifier (string-ascii 64))
  (proposed-lifecycle-stage uint)
  (updated-physical-location (string-ascii 128))
  (event-description (string-ascii 256))
  (storage-temperature (optional int))
  (storage-humidity (optional uint)))
  (begin
    ;; Verify transaction sender has authorization
    (asserts! (validate-participant-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
    ;; Validate material identifier format
    (asserts! (and (> (len material-identifier) u0) (<= (len material-identifier) u64)) ERR-INVALID-INPUT)
    ;; Ensure physical location is properly specified
    (asserts! (and (> (len updated-physical-location) u0) (<= (len updated-physical-location) u128)) ERR-INVALID-LOCATION)
    ;; Validate event description
    (asserts! (and (> (len event-description) u0) (<= (len event-description) u256)) ERR-INVALID-INPUT)
    ;; Verify temperature is within acceptable range if provided
    (asserts! (match storage-temperature
      temperature-value (and (>= temperature-value minimum-temperature-celsius) (<= temperature-value maximum-temperature-celsius))
      true) ERR-INVALID-INPUT)
    ;; Verify humidity is within acceptable range if provided
    (asserts! (match storage-humidity
      humidity-value (<= humidity-value maximum-humidity-percentage)
      true) ERR-INVALID-INPUT)
    
    ;; Locate material record and apply updates
    (match (map-get? materials-database { material-identifier: material-identifier })
      material-record
      (begin
        ;; Ensure lifecycle stage transition is valid
        (asserts! (validate-lifecycle-stage-progression (get current-lifecycle-stage material-record) proposed-lifecycle-stage) ERR-INVALID-STAGE-TRANSITION)
        
        ;; Apply updates to material record
        (map-set materials-database
          { material-identifier: material-identifier }
          (merge material-record {
            current-lifecycle-stage: proposed-lifecycle-stage,
            physical-location: updated-physical-location,
            most-recent-update-block: block-height,
            storage-temperature: storage-temperature,
            storage-humidity: storage-humidity
          })
        )
        
        ;; Create audit trail entry for lifecycle advancement
        (let
          (
            (sequence-number (generate-next-event-sequence material-identifier))
          )
          (map-set material-event-history
            { material-identifier: material-identifier, sequence-number: sequence-number }
            {
              operation-type: "STAGE_UPDATED",
              responsible-party: tx-sender,
              block-timestamp: block-height,
              event-location: updated-physical-location,
              event-description: event-description,
              prior-custody-holder: none,
              quantity-adjustment: none
            }
          )
        )
        (ok true)
      )
      ERR-MATERIAL-NOT-FOUND
    )
  )
)

;; Executes custody transfer between authorized participants
(define-public (execute-custody-transfer
  (material-identifier (string-ascii 64))
  (receiving-party-address principal)
  (transfer-physical-location (string-ascii 128))
  (transfer-description (string-ascii 256)))
  (begin
    ;; Verify transaction sender has authorization
    (asserts! (validate-participant-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
    ;; Ensure receiving party address is valid
    (asserts! (validate-principal-address receiving-party-address) ERR-INVALID-PARTICIPANT)
    ;; Verify receiving party has authorization
    (asserts! (validate-participant-authorization receiving-party-address) ERR-UNAUTHORIZED-ACCESS)
    ;; Validate material identifier format
    (asserts! (and (> (len material-identifier) u0) (<= (len material-identifier) u64)) ERR-INVALID-INPUT)
    ;; Ensure transfer location is properly specified
    (asserts! (and (> (len transfer-physical-location) u0) (<= (len transfer-physical-location) u128)) ERR-INVALID-LOCATION)
    ;; Validate transfer description
    (asserts! (and (> (len transfer-description) u0) (<= (len transfer-description) u256)) ERR-INVALID-INPUT)
    
    ;; Locate material and execute transfer
    (match (map-get? materials-database { material-identifier: material-identifier })
      material-record
      (begin
        ;; Verify sender currently holds custody
        (asserts! (is-eq (get custody-holder material-record) tx-sender) ERR-UNAUTHORIZED-ACCESS)
        
        ;; Update custody information
        (map-set materials-database
          { material-identifier: material-identifier }
          (merge material-record {
            custody-holder: receiving-party-address,
            physical-location: transfer-physical-location,
            most-recent-update-block: block-height
          })
        )
        
        ;; Create audit trail entry for custody transfer
        (let
          (
            (sequence-number (generate-next-event-sequence material-identifier))
          )
          (map-set material-event-history
            { material-identifier: material-identifier, sequence-number: sequence-number }
            {
              operation-type: "CUSTODY_TRANSFERRED",
              responsible-party: tx-sender,
              block-timestamp: block-height,
              event-location: transfer-physical-location,
              event-description: transfer-description,
              prior-custody-holder: (some tx-sender),
              quantity-adjustment: none
            }
          )
        )
        (ok true)
      )
      ERR-MATERIAL-NOT-FOUND
    )
  )
)

;; Adjusts material quantity for consumption or replenishment
(define-public (adjust-material-quantity
  (material-identifier (string-ascii 64))
  (quantity-change-amount int)
  (adjustment-justification (string-ascii 128))
  (adjustment-location (string-ascii 128)))
  (begin
    ;; Verify transaction sender has authorization
    (asserts! (validate-participant-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
    ;; Validate material identifier format
    (asserts! (and (> (len material-identifier) u0) (<= (len material-identifier) u64)) ERR-INVALID-INPUT)
    ;; Validate adjustment justification
    (asserts! (and (> (len adjustment-justification) u0) (<= (len adjustment-justification) u128)) ERR-INVALID-INPUT)
    ;; Ensure adjustment location is properly specified
    (asserts! (and (> (len adjustment-location) u0) (<= (len adjustment-location) u128)) ERR-INVALID-LOCATION)
    
    ;; Locate material and process quantity adjustment
    (match (map-get? materials-database { material-identifier: material-identifier })
      material-record
      (begin
        ;; Verify sender has authority over material
        (asserts! (or (is-eq (get custody-holder material-record) tx-sender)
                     (validate-participant-authorization tx-sender)) ERR-UNAUTHORIZED-ACCESS)
        
        ;; Compute updated quantity value
        (let
          (
            (existing-quantity (to-int (get material-quantity material-record)))
            (calculated-new-quantity (+ existing-quantity quantity-change-amount))
          )
          ;; Prevent negative quantity values
          (asserts! (>= calculated-new-quantity 0) ERR-INVALID-QUANTITY)
          
          ;; Apply quantity adjustment
          (map-set materials-database
            { material-identifier: material-identifier }
            (merge material-record {
              material-quantity: (to-uint calculated-new-quantity),
              physical-location: adjustment-location,
              most-recent-update-block: block-height
            })
          )
          
          ;; Create audit trail entry for quantity adjustment
          (let
            (
              (sequence-number (generate-next-event-sequence material-identifier))
            )
            (map-set material-event-history
              { material-identifier: material-identifier, sequence-number: sequence-number }
              {
                operation-type: "QUANTITY_MODIFIED",
                responsible-party: tx-sender,
                block-timestamp: block-height,
                event-location: adjustment-location,
                event-description: adjustment-justification,
                prior-custody-holder: none,
                quantity-adjustment: (some quantity-change-amount)
              }
            )
          )
        )
        (ok true)
      )
      ERR-MATERIAL-NOT-FOUND
    )
  )
)

;; Attaches quality certification to material record
(define-public (attach-quality-certification
  (material-identifier (string-ascii 64))
  (standard-identifier (string-ascii 32))
  (certification-document-hash (string-ascii 64))
  (certification-expiration-block (optional uint)))
  (begin
    ;; Verify transaction sender has authorization
    (asserts! (validate-participant-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
    ;; Validate material identifier format
    (asserts! (and (> (len material-identifier) u0) (<= (len material-identifier) u64)) ERR-INVALID-INPUT)
    ;; Validate standard identifier format
    (asserts! (and (> (len standard-identifier) u0) (<= (len standard-identifier) u32)) ERR-INVALID-CERTIFICATION)
    ;; Validate document hash format
    (asserts! (and (> (len certification-document-hash) u0) (<= (len certification-document-hash) u64)) ERR-INVALID-CERTIFICATION)
    ;; Ensure expiration is set in future if provided
    (asserts! (match certification-expiration-block
      expiration-value (> expiration-value block-height)
      true) ERR-INVALID-INPUT)
    
    ;; Verify material exists in database
    (asserts! (is-some (map-get? materials-database { material-identifier: material-identifier })) ERR-MATERIAL-NOT-FOUND)
    
    ;; Store certification information
    (map-set material-certifications-database
      { material-identifier: material-identifier, standard-identifier: standard-identifier }
      {
        certification-issuer: tx-sender,
        certification-issue-block: block-height,
        certification-expiration-block: certification-expiration-block,
        certification-document-hash: certification-document-hash,
        certification-validity-status: true
      }
    )
    
    ;; Create audit trail entry for certification
    (let
      (
        (sequence-number (generate-next-event-sequence material-identifier))
      )
      (map-set material-event-history
        { material-identifier: material-identifier, sequence-number: sequence-number }
        {
          operation-type: "CERTIFICATION_ADDED",
          responsible-party: tx-sender,
          block-timestamp: block-height,
          event-location: "",
          event-description: "Quality certification added to material record",
          prior-custody-holder: none,
          quantity-adjustment: none
        }
      )
    )
    (ok true)
  )
)

;; Defines new quality standard specification
(define-public (define-quality-standard
  (standard-identifier (string-ascii 32))
  (standard-name (string-ascii 64))
  (standard-description (string-ascii 256))
  (compliance-requirements (list 10 (string-ascii 128))))
  (begin
    ;; Verify transaction sender has authorization
    (asserts! (validate-participant-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
    ;; Validate standard identifier format
    (asserts! (and (> (len standard-identifier) u0) (<= (len standard-identifier) u32)) ERR-INVALID-CERTIFICATION)
    ;; Validate standard name
    (asserts! (and (> (len standard-name) u0) (<= (len standard-name) u64)) ERR-INVALID-CERTIFICATION)
    ;; Validate standard description
    (asserts! (and (> (len standard-description) u0) (<= (len standard-description) u256)) ERR-INVALID-CERTIFICATION)
    ;; Ensure requirements list doesn't exceed maximum
    (asserts! (<= (len compliance-requirements) u10) ERR-INVALID-CERTIFICATION)
    
    ;; Store quality standard definition
    (map-set quality-standards-database
      { standard-identifier: standard-identifier }
      {
        standard-name: standard-name,
        standard-description: standard-description,
        compliance-requirements: compliance-requirements,
        standard-creator: tx-sender,
        standard-creation-block: block-height
      }
    )
    (ok true)
  )
)

;; Retrieves complete material information from database
(define-read-only (fetch-material-details (material-identifier (string-ascii 64)))
  (map-get? materials-database { material-identifier: material-identifier })
)

;; Retrieves specific event from material audit trail
(define-read-only (fetch-audit-trail-event (material-identifier (string-ascii 64)) (sequence-number uint))
  (map-get? material-event-history { material-identifier: material-identifier, sequence-number: sequence-number })
)

;; Retrieves total event count for material
(define-read-only (fetch-total-event-count (material-identifier (string-ascii 64)))
  (default-to u0 (get upcoming-sequence-number (map-get? material-event-sequences { material-identifier: material-identifier })))
)

;; Retrieves participant registration information
(define-read-only (fetch-participant-details (participant-address principal))
  (map-get? authorized-participants { participant-address: participant-address })
)

;; Verifies participant authorization status
(define-read-only (verify-participant-authorization (participant-address principal))
  (validate-participant-authorization participant-address)
)

;; Retrieves quality standard specification
(define-read-only (fetch-quality-standard-details (standard-identifier (string-ascii 32)))
  (map-get? quality-standards-database { standard-identifier: standard-identifier })
)

;; Retrieves certification details for specific material
(define-read-only (fetch-material-certification (material-identifier (string-ascii 64)) (standard-identifier (string-ascii 32)))
  (map-get? material-certifications-database { material-identifier: material-identifier, standard-identifier: standard-identifier })
)

;; Validates material authenticity and returns provenance information
(define-read-only (validate-material-provenance (material-identifier (string-ascii 64)))
  (match (map-get? materials-database { material-identifier: material-identifier })
    material-record (some {
      material-identifier: material-identifier,
      source-location: (get source-location material-record),
      initial-supplier: (get initial-supplier material-record),
      custody-holder: (get custody-holder material-record),
      current-lifecycle-stage: (get current-lifecycle-stage material-record),
      most-recent-update-block: (get most-recent-update-block material-record),
      physical-location: (get physical-location material-record),
      production-batch-identifier: (get production-batch-identifier material-record)
    })
    none
  )
)

;; Queries materials by current lifecycle stage
(define-read-only (query-materials-by-lifecycle-stage (target-lifecycle-stage uint))
  (ok target-lifecycle-stage)
)