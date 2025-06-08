(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-SCORE (err u101))
(define-constant ERR-USER-NOT-FOUND (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))

(define-data-var admin principal tx-sender)
(define-data-var min-stake-amount uint u1000)
(define-data-var min-payment-amount uint u100)

(define-map user-scores
    principal
    {
        credit-score: uint,
        total-payments: uint,
        stake-amount: uint,
        payment-history: (list 10 uint),
        last-update: uint,
    }
)

(define-map staking-data
    principal
    {
        amount: uint,
        start-time: uint,
        duration: uint,
    }
)

(define-read-only (get-credit-score (user principal))
    (match (map-get? user-scores user)
        score-data (ok (get credit-score score-data))
        (err ERR-USER-NOT-FOUND)
    )
)

(define-read-only (get-user-data (user principal))
    (match (map-get? user-scores user)
        score-data (ok score-data)
        (err ERR-USER-NOT-FOUND)
    )
)

(define-public (initialize-user)
    (let ((initial-data {
            credit-score: u500,
            total-payments: u0,
            stake-amount: u0,
            payment-history: (list),
            last-update: burn-block-height,
        }))
        (ok (map-set user-scores tx-sender initial-data))
    )
)

(define-public (record-payment (amount uint))
    (let (
            (user-data (unwrap! (map-get? user-scores tx-sender) (err ERR-USER-NOT-FOUND)))
            (current-score (get credit-score user-data))
            (payment-history (get payment-history user-data))
        )
        (if (< amount (var-get min-payment-amount))
            (err ERR-INVALID-AMOUNT)
            (ok (map-set user-scores tx-sender
                (merge user-data {
                    credit-score: (+ current-score u10),
                    total-payments: (+ (get total-payments user-data) u1),
                    payment-history: (unwrap-panic (as-max-len? (append payment-history amount) u10)),
                    last-update: burn-block-height,
                })
            ))
        )
    )
)

(define-public (stake-tokens
        (amount uint)
        (duration uint)
    )
    (let (
            (user-data (unwrap! (map-get? user-scores tx-sender) (err ERR-USER-NOT-FOUND)))
            (current-score (get credit-score user-data))
        )
        (if (< amount (var-get min-stake-amount))
            (err ERR-INVALID-AMOUNT)
            (ok (map-set staking-data tx-sender {
                amount: amount,
                start-time: burn-block-height,
                duration: duration,
            }))
        )
    )
)

(define-public (update-credit-score
        (user principal)
        (new-score uint)
    )
    (if (is-eq tx-sender (var-get admin))
        (if (and (>= new-score u0) (<= new-score u1000))
            (match (map-get? user-scores user)
                score-data (ok (map-set user-scores user
                    (merge score-data {
                        credit-score: new-score,
                        last-update: burn-block-height,
                    })
                ))
                (err ERR-USER-NOT-FOUND)
            )
            (err ERR-INVALID-SCORE)
        )
        (err ERR-NOT-AUTHORIZED)
    )
)

(define-public (set-min-stake-amount (amount uint))
    (if (is-eq tx-sender (var-get admin))
        (ok (var-set min-stake-amount amount))
        (err ERR-NOT-AUTHORIZED)
    )
)

(define-public (set-min-payment-amount (amount uint))
    (if (is-eq tx-sender (var-get admin))
        (ok (var-set min-payment-amount amount))
        (err ERR-NOT-AUTHORIZED)
    )
)
