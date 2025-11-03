(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_MACHINE_NOT_FOUND (err u101))
(define-constant ERR_MACHINE_INACTIVE (err u102))
(define-constant ERR_BATCH_NOT_FOUND (err u103))
(define-constant ERR_BATCH_ALREADY_SIGNED (err u104))
(define-constant ERR_INVALID_QUALITY_SCORE (err u105))
(define-constant ERR_MACHINE_ALREADY_REGISTERED (err u106))
(define-constant ERR_INVALID_SIGNATURE (err u107))
(define-constant ERR_BATCH_EXPIRED (err u108))
(define-constant ERR_BATCH_ALREADY_RECALLED (err u109))
(define-constant ERR_RECALL_NOT_FOUND (err u110))

(define-data-var contract-owner principal CONTRACT_OWNER)
(define-data-var next-machine-id uint u1)
(define-data-var next-batch-id uint u1)
(define-data-var min-quality-threshold uint u70)
(define-data-var max-quality-threshold uint u100)
(define-data-var batch-expiry-blocks uint u144)

(define-map machines
  { machine-id: uint }
  {
    owner: principal,
    name: (string-ascii 64),
    location: (string-ascii 128),
    active: bool,
    total-batches: uint,
    registration-block: uint
  }
)

(define-map machine-owners
  { owner: principal }
  { machine-ids: (list 50 uint) }
)

(define-map batches
  { batch-id: uint }
  {
    machine-id: uint,
    product-type: (string-ascii 64),
    quality-score: uint,
    temperature: uint,
    pressure: uint,
    humidity: uint,
    created-block: uint,
    signed-block: (optional uint),
    signature-hash: (optional (buff 32)),
    verified: bool,
    metadata: (string-ascii 256)
  }
)

(define-map batch-signatures
  { batch-id: uint, machine-id: uint }
  {
    signature: (buff 65),
    timestamp: uint,
    verified: bool
  }
)

(define-map quality-alerts
  { batch-id: uint }
  {
    alert-type: (string-ascii 32),
    severity: uint,
    description: (string-ascii 128),
    resolved: bool
  }
)

(define-map batch-recalls
  { batch-id: uint }
  {
    recalled-by: principal,
    recall-block: uint,
    reason: (string-ascii 256),
    severity: uint,
    affected-products: uint,
    active: bool
  }
)

(define-public (register-machine (name (string-ascii 64)) (location (string-ascii 128)))
  (let (
    (machine-id (var-get next-machine-id))
    (caller tx-sender)
  )
    (asserts! (is-none (get-machine-by-owner caller)) ERR_MACHINE_ALREADY_REGISTERED)
    (map-set machines
      { machine-id: machine-id }
      {
        owner: caller,
        name: name,
        location: location,
        active: true,
        total-batches: u0,
        registration-block: stacks-block-height
      }
    )
    (map-set machine-owners
      { owner: caller }
      { machine-ids: (list machine-id) }
    )
    (var-set next-machine-id (+ machine-id u1))
    (ok machine-id)
  )
)

(define-public (create-batch 
  (machine-id uint) 
  (product-type (string-ascii 64))
  (quality-score uint)
  (temperature uint)
  (pressure uint)
  (humidity uint)
  (metadata (string-ascii 256))
)
  (let (
    (batch-id (var-get next-batch-id))
    (machine (unwrap! (map-get? machines { machine-id: machine-id }) ERR_MACHINE_NOT_FOUND))
    (caller tx-sender)
  )
    (asserts! (is-eq (get owner machine) caller) ERR_UNAUTHORIZED)
    (asserts! (get active machine) ERR_MACHINE_INACTIVE)
    (asserts! (and (>= quality-score u0) (<= quality-score u100)) ERR_INVALID_QUALITY_SCORE)
    
    (map-set batches
      { batch-id: batch-id }
      {
        machine-id: machine-id,
        product-type: product-type,
        quality-score: quality-score,
        temperature: temperature,
        pressure: pressure,
        humidity: humidity,
        created-block: stacks-block-height,
        signed-block: none,
        signature-hash: none,
        verified: false,
        metadata: metadata
      }
    )
    
    (map-set machines
      { machine-id: machine-id }
      (merge machine { total-batches: (+ (get total-batches machine) u1) })
    )
    
    (var-set next-batch-id (+ batch-id u1))
    
    (if (< quality-score (var-get min-quality-threshold))
      (begin
        (map-set quality-alerts
          { batch-id: batch-id }
          {
            alert-type: "LOW_QUALITY",
            severity: u3,
            description: "Quality score below minimum threshold",
            resolved: false
          }
        )
        (ok batch-id)
      )
      (ok batch-id)
    )
  )
)

(define-public (sign-batch (batch-id uint) (signature (buff 65)))
  (let (
    (batch (unwrap! (map-get? batches { batch-id: batch-id }) ERR_BATCH_NOT_FOUND))
    (machine-id (get machine-id batch))
    (machine (unwrap! (map-get? machines { machine-id: machine-id }) ERR_MACHINE_NOT_FOUND))
    (caller tx-sender)
    (current-block stacks-block-height)
  )
    (asserts! (is-eq (get owner machine) caller) ERR_UNAUTHORIZED)
    (asserts! (is-none (get signed-block batch)) ERR_BATCH_ALREADY_SIGNED)
    (asserts! (< (- current-block (get created-block batch)) (var-get batch-expiry-blocks)) ERR_BATCH_EXPIRED)
    
    (let (
      (signature-hash (sha256 signature))
    )
      (map-set batches
        { batch-id: batch-id }
        (merge batch {
          signed-block: (some current-block),
          signature-hash: (some signature-hash),
          verified: true
        })
      )
      
      (map-set batch-signatures
        { batch-id: batch-id, machine-id: machine-id }
        {
          signature: signature,
          timestamp: current-block,
          verified: true
        }
      )
      
      (ok true)
    )
  )
)

(define-public (update-machine-status (machine-id uint) (active bool))
  (let (
    (machine (unwrap! (map-get? machines { machine-id: machine-id }) ERR_MACHINE_NOT_FOUND))
    (caller tx-sender)
  )
    (asserts! (is-eq (get owner machine) caller) ERR_UNAUTHORIZED)
    (map-set machines
      { machine-id: machine-id }
      (merge machine { active: active })
    )
    (ok true)
  )
)

(define-public (resolve-quality-alert (batch-id uint))
  (let (
    (alert (unwrap! (map-get? quality-alerts { batch-id: batch-id }) ERR_BATCH_NOT_FOUND))
    (batch (unwrap! (map-get? batches { batch-id: batch-id }) ERR_BATCH_NOT_FOUND))
    (machine-id (get machine-id batch))
    (machine (unwrap! (map-get? machines { machine-id: machine-id }) ERR_MACHINE_NOT_FOUND))
    (caller tx-sender)
  )
    (asserts! (is-eq (get owner machine) caller) ERR_UNAUTHORIZED)
    (map-set quality-alerts
      { batch-id: batch-id }
      (merge alert { resolved: true })
    )
    (ok true)
  )
)

(define-public (set-quality-thresholds (min-threshold uint) (max-threshold uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_UNAUTHORIZED)
    (asserts! (and (<= min-threshold max-threshold) (<= max-threshold u100)) ERR_INVALID_QUALITY_SCORE)
    (var-set min-quality-threshold min-threshold)
    (var-set max-quality-threshold max-threshold)
    (ok true)
  )
)

(define-public (set-batch-expiry (blocks uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_UNAUTHORIZED)
    (var-set batch-expiry-blocks blocks)
    (ok true)
  )
)

(define-public (recall-batch 
  (batch-id uint) 
  (reason (string-ascii 256))
  (severity uint)
  (affected-products uint)
)
  (let (
    (batch (unwrap! (map-get? batches { batch-id: batch-id }) ERR_BATCH_NOT_FOUND))
    (machine-id (get machine-id batch))
    (machine (unwrap! (map-get? machines { machine-id: machine-id }) ERR_MACHINE_NOT_FOUND))
    (caller tx-sender)
    (current-block stacks-block-height)
  )
    (asserts! (is-eq (get owner machine) caller) ERR_UNAUTHORIZED)
    (asserts! (is-none (map-get? batch-recalls { batch-id: batch-id })) ERR_BATCH_ALREADY_RECALLED)
    
    (map-set batch-recalls
      { batch-id: batch-id }
      {
        recalled-by: caller,
        recall-block: current-block,
        reason: reason,
        severity: severity,
        affected-products: affected-products,
        active: true
      }
    )
    (ok true)
  )
)

(define-public (close-recall (batch-id uint))
  (let (
    (recall (unwrap! (map-get? batch-recalls { batch-id: batch-id }) ERR_RECALL_NOT_FOUND))
    (batch (unwrap! (map-get? batches { batch-id: batch-id }) ERR_BATCH_NOT_FOUND))
    (machine-id (get machine-id batch))
    (machine (unwrap! (map-get? machines { machine-id: machine-id }) ERR_MACHINE_NOT_FOUND))
    (caller tx-sender)
  )
    (asserts! (is-eq (get owner machine) caller) ERR_UNAUTHORIZED)
    (map-set batch-recalls
      { batch-id: batch-id }
      (merge recall { active: false })
    )
    (ok true)
  )
)

(define-read-only (get-machine (machine-id uint))
  (map-get? machines { machine-id: machine-id })
)

(define-read-only (get-batch (batch-id uint))
  (map-get? batches { batch-id: batch-id })
)

(define-read-only (get-batch-signature (batch-id uint) (machine-id uint))
  (map-get? batch-signatures { batch-id: batch-id, machine-id: machine-id })
)

(define-read-only (get-quality-alert (batch-id uint))
  (map-get? quality-alerts { batch-id: batch-id })
)

(define-read-only (get-machine-by-owner (owner principal))
  (map-get? machine-owners { owner: owner })
)

(define-read-only (is-batch-verified (batch-id uint))
  (match (map-get? batches { batch-id: batch-id })
    batch (get verified batch)
    false
  )
)

(define-read-only (is-quality-acceptable (batch-id uint))
  (match (map-get? batches { batch-id: batch-id })
    batch (>= (get quality-score batch) (var-get min-quality-threshold))
    false
  )
)

(define-read-only (get-machine-stats (machine-id uint))
  (match (map-get? machines { machine-id: machine-id })
    machine 
    (some {
      total-batches: (get total-batches machine),
      active: (get active machine),
      registration-block: (get registration-block machine)
    })
    none
  )
)

(define-read-only (get-batch-age (batch-id uint))
  (match (map-get? batches { batch-id: batch-id })
    batch (some (- stacks-block-height (get created-block batch)))
    none
  )
)

(define-read-only (is-batch-expired (batch-id uint))
  (match (get-batch-age batch-id)
    age (> age (var-get batch-expiry-blocks))
    true
  )
)

(define-read-only (get-quality-thresholds)
  {
    min: (var-get min-quality-threshold),
    max: (var-get max-quality-threshold)
  }
)

(define-read-only (get-contract-info)
  {
    owner: (var-get contract-owner),
    next-machine-id: (var-get next-machine-id),
    next-batch-id: (var-get next-batch-id),
    batch-expiry-blocks: (var-get batch-expiry-blocks)
  }
)

(define-read-only (get-batch-recall (batch-id uint))
  (map-get? batch-recalls { batch-id: batch-id })
)

(define-read-only (is-batch-recalled (batch-id uint))
  (match (map-get? batch-recalls { batch-id: batch-id })
    recall (get active recall)
    false
  )
)

(define-read-only (get-recall-info (batch-id uint))
  (match (map-get? batch-recalls { batch-id: batch-id })
    recall 
    (some {
      recalled-by: (get recalled-by recall),
      recall-block: (get recall-block recall),
      severity: (get severity recall),
      affected-products: (get affected-products recall),
      active: (get active recall)
    })
    none
  )
)

(define-private (validate-signature (batch-id uint) (signature (buff 65)) (public-key (buff 33)))
  (let (
    (batch (unwrap! (map-get? batches { batch-id: batch-id }) false))
    (message-hash (sha256 (concat 
      (unwrap-panic (to-consensus-buff? batch-id))
      (unwrap-panic (to-consensus-buff? (get machine-id batch)))
    )))
  )
    (secp256k1-verify message-hash signature public-key)
  )
)
