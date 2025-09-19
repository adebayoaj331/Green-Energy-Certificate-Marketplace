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
