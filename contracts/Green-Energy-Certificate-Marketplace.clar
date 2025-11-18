(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u401))
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-INVALID-AMOUNT (err u400))
(define-constant ERR-INSUFFICIENT-BALANCE (err u402))

(define-data-var certificate-counter uint u0)
(define-data-var marketplace-fee uint u25)
(define-data-var target-cert-id uint u0)

(define-map certificates uint {
    generator: principal,
    owner: principal,
    kwh-generated: uint,
    issue-block: uint,
    price: uint,
    for-sale: bool
})

(define-map user-balances principal uint)
(define-map user-certificates principal (list 100 uint))

(define-private (increment-counter)
    (begin
        (var-set certificate-counter (+ (var-get certificate-counter) u1))
        (var-get certificate-counter)
    )
)

(define-private (get-user-certificate-list (user principal))
    (default-to (list) (map-get? user-certificates user))
)

(define-private (add-certificate-to-user (user principal) (cert-id uint))
    (let ((current-certs (get-user-certificate-list user)))
        (map-set user-certificates user (unwrap-panic (as-max-len? (append current-certs cert-id) u100)))
    )
)

(define-private (remove-certificate-from-user (user principal) (cert-id uint))
    (begin
        (var-set target-cert-id cert-id)
        (let ((current-certs (get-user-certificate-list user)))
            (map-set user-certificates user (fold filter-cert current-certs (list)))
        )
    )
)

(define-private (filter-cert (cert uint) (acc (list 100 uint)))
    (if (is-eq cert (var-get target-cert-id))
        acc
        (unwrap-panic (as-max-len? (append acc cert) u100))
    )
)

(define-read-only (get-certificate (cert-id uint))
    (map-get? certificates cert-id)
)

(define-read-only (get-user-certificates (user principal))
    (map-get? user-certificates user)
)

(define-read-only (get-certificate-count)
    (var-get certificate-counter)
)

(define-read-only (get-marketplace-fee)
    (var-get marketplace-fee)
)

(define-public (mint-certificate (kwh-generated uint))
    (let ((cert-id (increment-counter))
          (current-block stacks-block-height))
        (if (> kwh-generated u0)
            (begin
                (map-set certificates cert-id {
                    generator: tx-sender,
                    owner: tx-sender,
                    kwh-generated: kwh-generated,
                    issue-block: current-block,
                    price: u0,
                    for-sale: false
                })
                (add-certificate-to-user tx-sender cert-id)
                (ok cert-id)
            )
            ERR-INVALID-AMOUNT
        )
    )
)

(define-public (list-for-sale (cert-id uint) (price uint))
    (let ((certificate (unwrap! (map-get? certificates cert-id) ERR-NOT-FOUND)))
        (if (and (is-eq (get owner certificate) tx-sender) (> price u0))
            (begin
                (map-set certificates cert-id (merge certificate {price: price, for-sale: true}))
                (ok true)
            )
            (if (is-eq (get owner certificate) tx-sender)
                ERR-INVALID-AMOUNT
                ERR-NOT-AUTHORIZED
            )
        )
    )
)

(define-public (remove-from-sale (cert-id uint))
    (let ((certificate (unwrap! (map-get? certificates cert-id) ERR-NOT-FOUND)))
        (if (is-eq (get owner certificate) tx-sender)
            (begin
                (map-set certificates cert-id (merge certificate {price: u0, for-sale: false}))
                (ok true)
            )
            ERR-NOT-AUTHORIZED
        )
    )
)

(define-public (buy-certificate (cert-id uint))
    (let ((certificate (unwrap! (map-get? certificates cert-id) ERR-NOT-FOUND))
          (seller (get owner certificate))
          (price (get price certificate))
          (fee (/ (* price (var-get marketplace-fee)) u1000)))
        (if (and (get for-sale certificate) (> price u0) (not (is-eq tx-sender seller)))
            (begin
                (try! (stx-transfer? price tx-sender seller))
                (try! (stx-transfer? fee tx-sender CONTRACT-OWNER))
                (map-set certificates cert-id (merge certificate {
                    owner: tx-sender,
                    price: u0,
                    for-sale: false
                }))
                (remove-certificate-from-user seller cert-id)
                (add-certificate-to-user tx-sender cert-id)
                (ok true)
            )
            (if (not (get for-sale certificate))
                ERR-NOT-FOUND
                (if (is-eq tx-sender seller)
                    ERR-NOT-AUTHORIZED
                    ERR-INVALID-AMOUNT
                )
            )
        )
    )
)

(define-public (transfer-certificate (cert-id uint) (recipient principal))
    (let ((certificate (unwrap! (map-get? certificates cert-id) ERR-NOT-FOUND)))
        (if (and (is-eq (get owner certificate) tx-sender) (not (get for-sale certificate)))
            (begin
                (map-set certificates cert-id (merge certificate {owner: recipient}))
                (remove-certificate-from-user tx-sender cert-id)
                (add-certificate-to-user recipient cert-id)
                (ok true)
            )
            ERR-NOT-AUTHORIZED
        )
    )
)

(define-public (set-marketplace-fee (new-fee uint))
    (if (is-eq tx-sender CONTRACT-OWNER)
        (if (<= new-fee u100)
            (begin
                (var-set marketplace-fee new-fee)
                (ok true)
            )
            ERR-INVALID-AMOUNT
        )
        ERR-NOT-AUTHORIZED
    )
)

(define-read-only (get-certificates-for-sale)
    (let ((total-certs (var-get certificate-counter)))
        (filter is-for-sale (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10 u11 u12 u13 u14 u15 u16 u17 u18 u19 u20))
    )
)

(define-private (is-for-sale (cert-id uint))
    (match (map-get? certificates cert-id)
        certificate (get for-sale certificate)
        false
    )
)

(define-read-only (calculate-environmental-impact (cert-id uint))
    (match (map-get? certificates cert-id)
        certificate 
        (let ((kwh (get kwh-generated certificate))
              (co2-saved (/ (* kwh u82) u100)))
            (ok {kwh-generated: kwh, co2-saved-kg: co2-saved})
        )
        ERR-NOT-FOUND
    )
)


(define-data-var bundle-counter uint u0)

(define-map bundles uint {
    creator: principal,
    owner: principal,
    certificate-ids: (list 20 uint),
    total-kwh: uint,
    price: uint,
    for-sale: bool,
    bundle-size: uint
})

(define-map user-bundles principal (list 50 uint))

(define-constant ERR-BUNDLE-LIMIT (err u405))
(define-constant ERR-ALREADY-BUNDLED (err u406))

(define-private (increment-bundle-counter)
    (begin
        (var-set bundle-counter (+ (var-get bundle-counter) u1))
        (var-get bundle-counter)
    )
)

(define-public (create-bundle (cert-ids (list 20 uint)))
    (let ((bundle-id (increment-bundle-counter))
          (total-kwh (fold sum-certificate-kwh cert-ids u0)))
        (begin
            (asserts! (> (len cert-ids) u0) ERR-INVALID-AMOUNT)
            (asserts! (get valid (verify-ownership-all cert-ids tx-sender)) ERR-NOT-AUTHORIZED)
            (map-set bundles bundle-id {
                creator: tx-sender,
                owner: tx-sender,
                certificate-ids: cert-ids,
                total-kwh: total-kwh,
                price: u0,
                for-sale: false,
                bundle-size: (len cert-ids)
            })
            (ok bundle-id)
        )
    )
)

(define-public (list-bundle-for-sale (bundle-id uint) (price uint))
    (let ((bundle (unwrap! (map-get? bundles bundle-id) ERR-NOT-FOUND)))
        (asserts! (is-eq (get owner bundle) tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (> price u0) ERR-INVALID-AMOUNT)
        (ok (map-set bundles bundle-id (merge bundle {price: price, for-sale: true})))
    )
)

(define-public (buy-bundle (bundle-id uint))
    (let ((bundle (unwrap! (map-get? bundles bundle-id) ERR-NOT-FOUND))
          (seller (get owner bundle))
          (price (get price bundle))
          (fee (/ (* price (var-get marketplace-fee)) u1000)))
        (asserts! (get for-sale bundle) ERR-NOT-FOUND)
        (asserts! (not (is-eq tx-sender seller)) ERR-NOT-AUTHORIZED)
        (try! (stx-transfer? price tx-sender seller))
        (try! (stx-transfer? fee tx-sender CONTRACT-OWNER))
        (map-set bundles bundle-id (merge bundle {
            owner: tx-sender,
            price: u0,
            for-sale: false
        }))
        (ok true)
    )
)

(define-read-only (get-bundle (bundle-id uint))
    (map-get? bundles bundle-id)
)

(define-read-only (get-bundle-count)
    (var-get bundle-counter)
)

(define-private (sum-certificate-kwh (cert-id uint) (acc uint))
    (match (map-get? certificates cert-id)
        certificate (+ acc (get kwh-generated certificate))
        acc
    )
)

(define-private (verify-ownership-all (cert-ids (list 20 uint)) (owner principal))
    (fold check-ownership cert-ids {owner: owner, valid: true})
)

(define-private (check-ownership (cert-id uint) (state {owner: principal, valid: bool}))
    (if (get valid state)
        (match (map-get? certificates cert-id)
            certificate (merge state {valid: (is-eq (get owner certificate) (get owner state))})
            (merge state {valid: false})
        )
        state
    )
)


(define-data-var retirement-counter uint u0)

(define-map retired-certificates uint {
    original-owner: principal,
    kwh-retired: uint,
    retirement-block: uint,
    retirement-timestamp: uint,
    reason: (string-ascii 100)
})

(define-map user-retirement-stats principal {
    total-certificates-retired: uint,
    total-kwh-retired: uint,
    total-co2-offset-kg: uint
})

(define-constant ERR-ALREADY-RETIRED (err u407))
(define-constant ERR-CERT-FOR-SALE (err u408))

(define-private (increment-retirement-counter)
    (begin
        (var-set retirement-counter (+ (var-get retirement-counter) u1))
        (var-get retirement-counter)
    )
)

(define-public (retire-certificate (cert-id uint) (reason (string-ascii 100)))
    (let ((certificate (unwrap! (map-get? certificates cert-id) ERR-NOT-FOUND)))
        (asserts! (is-eq (get owner certificate) tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (not (get for-sale certificate)) ERR-CERT-FOR-SALE)
        (asserts! (is-none (map-get? retired-certificates cert-id)) ERR-ALREADY-RETIRED)
        (let ((kwh (get kwh-generated certificate))
              (co2-offset (/ (* kwh u82) u100))
              (current-stats (default-to {total-certificates-retired: u0, total-kwh-retired: u0, total-co2-offset-kg: u0} 
                  (map-get? user-retirement-stats tx-sender))))
            (map-set retired-certificates cert-id {
                original-owner: tx-sender,
                kwh-retired: kwh,
                retirement-block: stacks-block-height,
                retirement-timestamp: stacks-block-height,
                reason: reason
            })
            (map-set user-retirement-stats tx-sender {
                total-certificates-retired: (+ (get total-certificates-retired current-stats) u1),
                total-kwh-retired: (+ (get total-kwh-retired current-stats) kwh),
                total-co2-offset-kg: (+ (get total-co2-offset-kg current-stats) co2-offset)
            })
            (map-delete certificates cert-id)
            (remove-certificate-from-user tx-sender cert-id)
            (increment-retirement-counter)
            (ok {retired: true, co2-offset-kg: co2-offset})
        )
    )
)

(define-read-only (get-retirement-record (cert-id uint))
    (map-get? retired-certificates cert-id)
)

(define-read-only (get-user-retirement-stats (user principal))
    (map-get? user-retirement-stats user)
)

(define-read-only (get-total-retirements)
    (var-get retirement-counter)
)

(define-read-only (is-certificate-retired (cert-id uint))
    (is-some (map-get? retired-certificates cert-id))
)