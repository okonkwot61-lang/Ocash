;; ocash-app
;; Clarity contract for a decentralized micro-loan platform

(define-data-var loan-counter uint u0)

(define-map loans
    { id: uint }
    {
        borrower: principal,
        amount: uint,
        lender: (optional principal),
        status: (string-ascii 10),
    }
)

;; Request a micro-loan (in uSTX)
(define-public (request-loan (amount uint))
    (begin
        (asserts! (> amount u0) (err u1))
        (let ((id (var-get loan-counter)))
            (map-set loans { id: id } {
                borrower: tx-sender,
                amount: amount,
                lender: none,
                status: "open",
            })
            (var-set loan-counter (+ id u1))
            (ok id)
        )
    )
)

;; Fund an open loan
(define-public (fund-loan (id uint))
    (match (map-get? loans { id: id })
        loan
        (if (is-eq (get status loan) "open")
            (begin
                (try! (stx-transfer? (get amount loan) tx-sender (get borrower loan)))
                (map-set loans { id: id } {
                    borrower: (get borrower loan),
                    amount: (get amount loan),
                    lender: (some tx-sender),
                    status: "funded",
                })
                (ok "Loan funded")
            )
            (err u2)
        )
        ;; not open
        (err u3)
    )
    ;; loan not found
)

;; Repay a funded loan
(define-public (repay-loan (id uint))
    (match (map-get? loans { id: id })
        loan
        (if (and (is-eq (get status loan) "funded") (is-eq tx-sender (get borrower loan)))
            (begin
                (try! (stx-transfer? (get amount loan) tx-sender
                    (unwrap! (get lender loan) (err u4))
                ))
                (map-set loans { id: id } {
                    borrower: (get borrower loan),
                    amount: (get amount loan),
                    lender: (get lender loan),
                    status: "repaid",
                })
                (ok "Loan repaid")
            )
            (err u5)
        )
        ;; not funded or not borrower
        (err u6)
    )
    ;; loan not found
)