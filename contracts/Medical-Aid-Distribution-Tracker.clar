(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_INVALID_AMOUNT (err u102))
(define-constant ERR_INSUFFICIENT_STOCK (err u103))
(define-constant ERR_ALREADY_EXISTS (err u104))
(define-constant ERR_INVALID_STATUS (err u105))

(define-constant ERR_ALERT_NOT_FOUND (err u200))
(define-constant ERR_ALERT_RESOLVED (err u201))
(define-constant ERR_INVALID_PRIORITY (err u202))

(define-constant ERR_QC_NOT_FOUND (err u300))
(define-constant ERR_QC_ALREADY_EXISTS (err u301))
(define-constant ERR_INVALID_QC_STATUS (err u302))

(define-constant ERR_ITEM_EXPIRED (err u400))
(define-constant ERR_NOTIFICATION_EXISTS (err u401))

(define-constant ERR_DONOR_NOT_FOUND (err u600))
(define-constant POINTS_PER_DONATION  u10)
(define-constant POINTS_PER_QUANTITY  u1)

(define-data-var next-expiry-notification-id uint u1)


(define-data-var next-qc-id uint u1)

(define-data-var next-alert-id uint u1)

(define-data-var next-donation-id uint u1)
(define-data-var next-distribution-id uint u1)
(define-data-var next-item-id uint u1)

(define-map authorized-distributors principal bool)
(define-map authorized-donors principal bool)

(define-map medical-items
  uint
  {
    name: (string-ascii 100),
    category: (string-ascii 50),
    unit: (string-ascii 20),
    total-stock: uint,
    available-stock: uint,
    expiry-date: uint,
    created-at: uint
  }
)

(define-map donations
  uint
  {
    donor: principal,
    item-id: uint,
    quantity: uint,
    batch-number: (string-ascii 50),
    donation-date: uint,
    status: (string-ascii 20),
    notes: (string-ascii 200)
  }
)

(define-map distributions
  uint
  {
    distributor: principal,
    recipient: (string-ascii 100),
    item-id: uint,
    quantity: uint,
    distribution-date: uint,
    location: (string-ascii 100),
    status: (string-ascii 20),
    recipient-contact: (string-ascii 50)
  }
)

(define-map item-donation-history
  { item-id: uint, donation-id: uint }
  bool
)

(define-map item-distribution-history
  { item-id: uint, distribution-id: uint }
  bool
)

(define-read-only (get-medical-item (item-id uint))
  (map-get? medical-items item-id)
)

(define-read-only (get-donation (donation-id uint))
  (map-get? donations donation-id)
)

(define-read-only (get-distribution (distribution-id uint))
  (map-get? distributions distribution-id)
)

(define-read-only (is-authorized-donor (donor principal))
  (default-to false (map-get? authorized-donors donor))
)

(define-read-only (is-authorized-distributor (distributor principal))
  (default-to false (map-get? authorized-distributors distributor))
)

(define-read-only (get-item-stock (item-id uint))
  (match (map-get? medical-items item-id)
    item (ok (get available-stock item))
    ERR_NOT_FOUND
  )
)

(define-read-only (get-total-donations)
  (- (var-get next-donation-id) u1)
)

(define-read-only (get-total-distributions)
  (- (var-get next-distribution-id) u1)
)

(define-read-only (get-total-items)
  (- (var-get next-item-id) u1)
)

(define-public (authorize-donor (donor principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (ok (map-set authorized-donors donor true))
  )
)

(define-public (authorize-distributor (distributor principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (ok (map-set authorized-distributors distributor true))
  )
)

(define-public (revoke-donor (donor principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (ok (map-delete authorized-donors donor))
  )
)

(define-public (revoke-distributor (distributor principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (ok (map-delete authorized-distributors distributor))
  )
)

(define-public (create-medical-item 
  (name (string-ascii 100))
  (category (string-ascii 50))
  (unit (string-ascii 20))
  (expiry-date uint)
)
  (let
    (
      (item-id (var-get next-item-id))
    )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (> expiry-date stacks-block-height) ERR_INVALID_AMOUNT)
    
    (map-set medical-items item-id
      {
        name: name,
        category: category,
        unit: unit,
        total-stock: u0,
        available-stock: u0,
        expiry-date: expiry-date,
        created-at: stacks-block-height
      }
    )
    
    (var-set next-item-id (+ item-id u1))
    (ok item-id)
  )
)

(define-public (record-donation
  (item-id uint)
  (quantity uint)
  (batch-number (string-ascii 50))
  (notes (string-ascii 200))
)
  (let
    (
      (donation-id (var-get next-donation-id))
      (item (unwrap! (map-get? medical-items item-id) ERR_NOT_FOUND))
    )
    (asserts! (or (is-authorized-donor tx-sender) (is-eq tx-sender CONTRACT_OWNER)) ERR_UNAUTHORIZED)
    (asserts! (> quantity u0) ERR_INVALID_AMOUNT)
    
    (map-set donations donation-id
      {
        donor: tx-sender,
        item-id: item-id,
        quantity: quantity,
        batch-number: batch-number,
        donation-date: stacks-block-height,
        status: "received",
        notes: notes
      }
    )
    
    (map-set medical-items item-id
      (merge item
        {
          total-stock: (+ (get total-stock item) quantity),
          available-stock: (+ (get available-stock item) quantity)
        }
      )
    )
    
    (map-set item-donation-history { item-id: item-id, donation-id: donation-id } true)
    (var-set next-donation-id (+ donation-id u1))
    (ok donation-id)
  )
)

(define-public (record-distribution
  (item-id uint)
  (quantity uint)
  (recipient (string-ascii 100))
  (location (string-ascii 100))
  (recipient-contact (string-ascii 50))
)
  (let
    (
      (distribution-id (var-get next-distribution-id))
      (item (unwrap! (map-get? medical-items item-id) ERR_NOT_FOUND))
    )
    (asserts! (or (is-authorized-distributor tx-sender) (is-eq tx-sender CONTRACT_OWNER)) ERR_UNAUTHORIZED)
    (asserts! (> quantity u0) ERR_INVALID_AMOUNT)
    (asserts! (>= (get available-stock item) quantity) ERR_INSUFFICIENT_STOCK)
    
    (map-set distributions distribution-id
      {
        distributor: tx-sender,
        recipient: recipient,
        item-id: item-id,
        quantity: quantity,
        distribution-date: stacks-block-height,
        location: location,
        status: "distributed",
        recipient-contact: recipient-contact
      }
    )
    
    (map-set medical-items item-id
      (merge item
        {
          available-stock: (- (get available-stock item) quantity)
        }
      )
    )
    
    (map-set item-distribution-history { item-id: item-id, distribution-id: distribution-id } true)
    (var-set next-distribution-id (+ distribution-id u1))
    (ok distribution-id)
  )
)

(define-public (update-donation-status (donation-id uint) (new-status (string-ascii 20)))
  (let
    (
      (donation (unwrap! (map-get? donations donation-id) ERR_NOT_FOUND))
    )
    (asserts! (or (is-eq tx-sender (get donor donation)) (is-eq tx-sender CONTRACT_OWNER)) ERR_UNAUTHORIZED)
    
    (map-set donations donation-id
      (merge donation { status: new-status })
    )
    (ok true)
  )
)

(define-public (update-distribution-status (distribution-id uint) (new-status (string-ascii 20)))
  (let
    (
      (distribution (unwrap! (map-get? distributions distribution-id) ERR_NOT_FOUND))
    )
    (asserts! (or (is-eq tx-sender (get distributor distribution)) (is-eq tx-sender CONTRACT_OWNER)) ERR_UNAUTHORIZED)
    
    (map-set distributions distribution-id
      (merge distribution { status: new-status })
    )
    (ok true)
  )
)

(define-read-only (get-item-donation-count (item-id uint))
  (let
    (
      (total-donations (get-total-donations))
    )
    (fold count-item-donations (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10) { item-id: item-id, count: u0 })
  )
)

(define-private (count-item-donations (donation-id uint) (data { item-id: uint, count: uint }))
  (let
    (
      (donation (map-get? donations donation-id))
    )
    (match donation
      d (if (is-eq (get item-id d) (get item-id data))
          { item-id: (get item-id data), count: (+ (get count data) u1) }
          data)
      data
    )
  )
)

(define-read-only (get-item-distribution-count (item-id uint))
  (let
    (
      (total-distributions (get-total-distributions))
    )
    (fold count-item-distributions (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10) { item-id: item-id, count: u0 })
  )
)

(define-private (count-item-distributions (distribution-id uint) (data { item-id: uint, count: uint }))
  (let
    (
      (distribution (map-get? distributions distribution-id))
    )
    (match distribution
      d (if (is-eq (get item-id d) (get item-id data))
          { item-id: (get item-id data), count: (+ (get count data) u1) }
          data)
      data
    )
  )
)


(define-map emergency-alerts
  uint
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 300),
    required-item: (string-ascii 100),
    required-quantity: uint,
    priority: (string-ascii 10),
    location: (string-ascii 100),
    status: (string-ascii 20),
    created-at: uint,
    resolved-at: (optional uint)
  }
)

(define-map alert-responses
  { alert-id: uint, responder: principal }
  {
    committed-quantity: uint,
    response-date: uint,
    notes: (string-ascii 200)
  }
)

(define-read-only (get-emergency-alert (alert-id uint))
  (map-get? emergency-alerts alert-id)
)

(define-read-only (get-alert-response (alert-id uint) (responder principal))
  (map-get? alert-responses { alert-id: alert-id, responder: responder })
)

(define-read-only (get-total-alerts)
  (- (var-get next-alert-id) u1)
)

(define-public (create-emergency-alert
  (title (string-ascii 100))
  (description (string-ascii 300))
  (required-item (string-ascii 100))
  (required-quantity uint)
  (priority (string-ascii 10))
  (location (string-ascii 100))
)
  (let
    (
      (alert-id (var-get next-alert-id))
    )
    (asserts! (or (is-authorized-distributor tx-sender) (is-eq tx-sender CONTRACT_OWNER)) ERR_UNAUTHORIZED)
    (asserts! (> required-quantity u0) ERR_INVALID_AMOUNT)
    (asserts! (or (is-eq priority "low") (is-eq priority "medium") (is-eq priority "high") (is-eq priority "critical")) ERR_INVALID_PRIORITY)
    
    (map-set emergency-alerts alert-id
      {
        creator: tx-sender,
        title: title,
        description: description,
        required-item: required-item,
        required-quantity: required-quantity,
        priority: priority,
        location: location,
        status: "active",
        created-at: stacks-block-height,
        resolved-at: none
      }
    )
    
    (var-set next-alert-id (+ alert-id u1))
    (ok alert-id)
  )
)

(define-public (respond-to-alert (alert-id uint) (committed-quantity uint) (notes (string-ascii 200)))
  (let
    (
      (alert (unwrap! (map-get? emergency-alerts alert-id) ERR_ALERT_NOT_FOUND))
    )
    (asserts! (or (is-authorized-donor tx-sender) (is-authorized-distributor tx-sender) (is-eq tx-sender CONTRACT_OWNER)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status alert) "active") ERR_ALERT_RESOLVED)
    (asserts! (> committed-quantity u0) ERR_INVALID_AMOUNT)
    
    (map-set alert-responses { alert-id: alert-id, responder: tx-sender }
      {
        committed-quantity: committed-quantity,
        response-date: stacks-block-height,
        notes: notes
      }
    )
    (ok true)
  )
)

(define-public (resolve-alert (alert-id uint))
  (let
    (
      (alert (unwrap! (map-get? emergency-alerts alert-id) ERR_ALERT_NOT_FOUND))
    )
    (asserts! (or (is-eq tx-sender (get creator alert)) (is-eq tx-sender CONTRACT_OWNER)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status alert) "active") ERR_ALERT_RESOLVED)
    
    (map-set emergency-alerts alert-id
      (merge alert 
        { 
          status: "resolved",
          resolved-at: (some stacks-block-height)
        }
      )
    )
    (ok true)
  )
)

(define-map authorized-qc-controllers principal bool)

(define-map quality-checks
  uint
  {
    item-id: uint,
    controller: principal,
    check-type: (string-ascii 50),
    status: (string-ascii 20),
    notes: (string-ascii 300),
    check-date: uint,
    expiry-verified: bool,
    batch-number: (string-ascii 50)
  }
)

(define-read-only (get-quality-check (qc-id uint))
  (map-get? quality-checks qc-id)
)

(define-read-only (is-authorized-qc-controller (controller principal))
  (default-to false (map-get? authorized-qc-controllers controller))
)

(define-read-only (get-total-quality-checks)
  (- (var-get next-qc-id) u1)
)

(define-public (authorize-qc-controller (controller principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (ok (map-set authorized-qc-controllers controller true))
  )
)

(define-public (revoke-qc-controller (controller principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (ok (map-delete authorized-qc-controllers controller))
  )
)

(define-public (record-quality-check
  (item-id uint)
  (check-type (string-ascii 50))
  (notes (string-ascii 300))
  (expiry-verified bool)
  (batch-number (string-ascii 50))
)
  (let
    (
      (qc-id (var-get next-qc-id))
      (item (unwrap! (map-get? medical-items item-id) ERR_NOT_FOUND))
    )
    (asserts! (or (is-authorized-qc-controller tx-sender) (is-eq tx-sender CONTRACT_OWNER)) ERR_UNAUTHORIZED)
    
    (map-set quality-checks qc-id
      {
        item-id: item-id,
        controller: tx-sender,
        check-type: check-type,
        status: "passed",
        notes: notes,
        check-date: stacks-block-height,
        expiry-verified: expiry-verified,
        batch-number: batch-number
      }
    )
    
    (var-set next-qc-id (+ qc-id u1))
    (ok qc-id)
  )
)

(define-public (update-qc-status (qc-id uint) (new-status (string-ascii 20)))
  (let
    (
      (qc-check (unwrap! (map-get? quality-checks qc-id) ERR_QC_NOT_FOUND))
    )
    (asserts! (or (is-eq tx-sender (get controller qc-check)) (is-eq tx-sender CONTRACT_OWNER)) ERR_UNAUTHORIZED)
    (asserts! (or (is-eq new-status "passed") (is-eq new-status "failed") (is-eq new-status "pending")) ERR_INVALID_QC_STATUS)
    
    (map-set quality-checks qc-id
      (merge qc-check { status: new-status })
    )
    (ok true)
  )
)

(define-map category-buffer-days (string-ascii 50) uint)

(define-map expiry-notifications
  uint
  {
    item-id: uint,
    notification-type: (string-ascii 20),
    days-until-expiry: uint,
    created-at: uint,
    status: (string-ascii 20)
  }
)

(define-map item-expiry-status
  uint
  {
    is-expired: bool,
    days-remaining: int,
    last-checked: uint
  }
)

(define-read-only (get-expiry-notification (notification-id uint))
  (map-get? expiry-notifications notification-id)
)

(define-read-only (get-item-expiry-status (item-id uint))
  (map-get? item-expiry-status item-id)
)

(define-read-only (calculate-days-until-expiry (item-id uint))
  (match (map-get? medical-items item-id)
    item (ok (- (to-int (get expiry-date item)) (to-int stacks-block-height)))
    ERR_NOT_FOUND
  )
)

(define-read-only (is-item-expired (item-id uint))
  (let
    (
      (days-left (unwrap-panic (calculate-days-until-expiry item-id)))
    )
    (ok (<= days-left 0))
  )
)

(define-public (set-category-buffer (category (string-ascii 50)) (buffer-days uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (ok (map-set category-buffer-days category buffer-days))
  )
)

(define-public (check-item-expiry (item-id uint))
  (let
    (
      (item (unwrap! (map-get? medical-items item-id) ERR_NOT_FOUND))
      (days-left (unwrap-panic (calculate-days-until-expiry item-id)))
      (buffer-days (default-to u30 (map-get? category-buffer-days (get category item))))
    )
    (map-set item-expiry-status item-id
      {
        is-expired: (<= days-left 0),
        days-remaining: days-left,
        last-checked: stacks-block-height
      }
    )
    
    (if (and (> days-left 0) (<= days-left (to-int buffer-days)))
      (begin
        (unwrap-panic (create-expiry-notification item-id "warning" (to-uint days-left)))
        (ok true)
      )
      (if (<= days-left 0)
        (begin
          (unwrap-panic (create-expiry-notification item-id "expired" u0))
          (ok true)
        )
        (ok true)
      )
    )
  )
)

(define-private (create-expiry-notification (item-id uint) (notification-type (string-ascii 20)) (days-remaining uint))
  (let
    (
      (notification-id (var-get next-expiry-notification-id))
    )
    (map-set expiry-notifications notification-id
      {
        item-id: item-id,
        notification-type: notification-type,
        days-until-expiry: days-remaining,
        created-at: stacks-block-height,
        status: "active"
      }
    )
    
    (var-set next-expiry-notification-id (+ notification-id u1))
    (ok notification-id)
  )
)

(define-public (mark-expired-unavailable (item-id uint))
  (let
    (
      (item (unwrap! (map-get? medical-items item-id) ERR_NOT_FOUND))
    )
    (asserts! (unwrap-panic (is-item-expired item-id)) ERR_INVALID_STATUS)
    
    (map-set medical-items item-id
      (merge item { available-stock: u0 })
    )
    (ok true)
  )
)


(define-constant ERR_TRANSFER_NOT_FOUND (err u500))
(define-constant ERR_INVALID_TRANSFER (err u501))

(define-data-var next-transfer-id uint u1)

(define-map facility-transfers
  uint
  {
    from-distributor: principal,
    to-distributor: principal,
    item-id: uint,
    quantity: uint,
    from-location: (string-ascii 100),
    to-location: (string-ascii 100),
    transfer-date: uint,
    status: (string-ascii 20),
    reason: (string-ascii 200),
    completed-at: (optional uint)
  }
)

(define-map item-transfer-history
  { item-id: uint, transfer-id: uint }
  bool
)

(define-read-only (get-facility-transfer (transfer-id uint))
  (map-get? facility-transfers transfer-id)
)

(define-read-only (get-total-transfers)
  (- (var-get next-transfer-id) u1)
)

(define-public (execute-facility-transfer
  (to-distributor principal)
  (item-id uint)
  (quantity uint)
  (from-location (string-ascii 100))
  (to-location (string-ascii 100))
  (reason (string-ascii 200))
)
  (let
    (
      (transfer-id (var-get next-transfer-id))
      (item (unwrap! (map-get? medical-items item-id) ERR_NOT_FOUND))
    )
    (asserts! (is-authorized-distributor tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-authorized-distributor to-distributor) ERR_INVALID_TRANSFER)
    (asserts! (> quantity u0) ERR_INVALID_AMOUNT)
    (asserts! (>= (get available-stock item) quantity) ERR_INSUFFICIENT_STOCK)
    
    (map-set facility-transfers transfer-id
      {
        from-distributor: tx-sender,
        to-distributor: to-distributor,
        item-id: item-id,
        quantity: quantity,
        from-location: from-location,
        to-location: to-location,
        transfer-date: stacks-block-height,
        status: "in-transit",
        reason: reason,
        completed-at: none
      }
    )
    
    (map-set item-transfer-history { item-id: item-id, transfer-id: transfer-id } true)
    (var-set next-transfer-id (+ transfer-id u1))
    (ok transfer-id)
  )
)

(define-public (complete-transfer (transfer-id uint))
  (let
    (
      (transfer (unwrap! (map-get? facility-transfers transfer-id) ERR_TRANSFER_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get to-distributor transfer)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status transfer) "in-transit") ERR_INVALID_STATUS)
    
    (map-set facility-transfers transfer-id
      (merge transfer
        {
          status: "completed",
          completed-at: (some stacks-block-height)
        }
      )
    )
    (ok true)
  )
)


(define-map donor-stats
  principal
  {
    total-donations: uint,
    total-quantity-donated: uint,
    reputation-score: uint,
    first-donation-date: uint,
    last-donation-date: uint,
    tier: (string-ascii 20)
  }
)

(define-map reputation-tier-thresholds (string-ascii 20) uint)

(define-read-only (get-donor-stats (donor principal))
  (map-get? donor-stats donor)
)

(define-read-only (calculate-reputation-points (donation-count uint) (total-quantity uint))
  (+ (* donation-count POINTS_PER_DONATION) (* total-quantity POINTS_PER_QUANTITY))
)

(define-read-only (get-donor-tier (reputation-score uint))
  (if (>= reputation-score u1000)
    "platinum"
    (if (>= reputation-score u500)
      "gold"
      (if (>= reputation-score u200)
        "silver"
        "bronze"
      )
    )
  )
)

(define-public (initialize-reputation-tiers)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (map-set reputation-tier-thresholds "bronze" u0)
    (map-set reputation-tier-thresholds "silver" u200)
    (map-set reputation-tier-thresholds "gold" u500)
    (map-set reputation-tier-thresholds "platinum" u1000)
    (ok true)
  )
)

(define-public (update-donor-reputation (donor principal) (quantity uint))
  (let
    (
      (existing-stats (map-get? donor-stats donor))
      (current-block stacks-block-height)
    )
    (match existing-stats
      stats
        (let
          (
            (new-donation-count (+ (get total-donations stats) u1))
            (new-total-quantity (+ (get total-quantity-donated stats) quantity))
            (new-reputation (calculate-reputation-points new-donation-count new-total-quantity))
            (new-tier (get-donor-tier new-reputation))
          )
          (ok (map-set donor-stats donor
            {
              total-donations: new-donation-count,
              total-quantity-donated: new-total-quantity,
              reputation-score: new-reputation,
              first-donation-date: (get first-donation-date stats),
              last-donation-date: current-block,
              tier: new-tier
            }
          ))
        )
      (ok (map-set donor-stats donor
        {
          total-donations: u1,
          total-quantity-donated: quantity,
          reputation-score: (calculate-reputation-points u1 quantity),
          first-donation-date: current-block,
          last-donation-date: current-block,
          tier: "bronze"
        }
      ))
    )
  )
)