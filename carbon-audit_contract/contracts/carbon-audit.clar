;; title: carbon-audit
;; version: 1.0.0
;; summary: Carbon Credit Verification and Third-Party Audit System
;; description: A smart contract automating carbon credit verification and third-party audit processes

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_STATUS (err u103))
(define-constant ERR_INVALID_AMOUNT (err u104))
(define-constant ERR_NOT_AUDITOR (err u105))
(define-constant ERR_ALREADY_VERIFIED (err u106))
(define-constant ERR_NOT_VERIFIED (err u107))

;; Carbon credit status types
(define-constant STATUS_PENDING u0)
(define-constant STATUS_UNDER_AUDIT u1)
(define-constant STATUS_VERIFIED u2)
(define-constant STATUS_REJECTED u3)
(define-constant STATUS_RETIRED u4)

;; data vars
;;
(define-data-var next-credit-id uint u1)
(define-data-var next-audit-id uint u1)

;; data maps
;;

;; Auditor registry
(define-map auditors
    principal
    {
        name: (string-ascii 50),
        certified: bool,
        audits-completed: uint
    }
)

;; Carbon credits
(define-map carbon-credits
    uint ;; credit-id
    {
        issuer: principal,
        project-name: (string-ascii 100),
        amount: uint, ;; in tons of CO2
        issuance-date: uint,
        status: uint,
        verification-date: (optional uint),
        verified-by: (optional principal),
        metadata-uri: (string-ascii 256)
    }
)

;; Audit records
(define-map audits
    uint ;; audit-id
    {
        credit-id: uint,
        auditor: principal,
        audit-date: uint,
        result: bool, ;; true = approved, false = rejected
        notes: (string-ascii 500),
        evidence-uri: (string-ascii 256)
    }
)

;; Mapping of credit-id to list of audit-ids
(define-map credit-audits
    uint ;; credit-id
    (list 20 uint) ;; list of audit-ids
)

;; public functions
;;

;; Register a new auditor (only contract owner can do this)
(define-public (register-auditor (auditor principal) (name (string-ascii 50)))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (is-none (map-get? auditors auditor)) ERR_ALREADY_EXISTS)
        (ok (map-set auditors auditor {
            name: name,
            certified: true,
            audits-completed: u0
        }))
    )
)

;; Revoke auditor certification
(define-public (revoke-auditor (auditor principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (is-some (map-get? auditors auditor)) ERR_NOT_FOUND)
        (ok (map-set auditors auditor
            (merge (unwrap-panic (map-get? auditors auditor)) { certified: false })
        ))
    )
)

;; Issue a new carbon credit
(define-public (issue-carbon-credit
    (project-name (string-ascii 100))
    (amount uint)
    (metadata-uri (string-ascii 256)))
    (let
        (
            (credit-id (var-get next-credit-id))
        )
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (map-set carbon-credits credit-id {
            issuer: tx-sender,
            project-name: project-name,
            amount: amount,
            issuance-date: stacks-block-height,
            status: STATUS_PENDING,
            verification-date: none,
            verified-by: none,
            metadata-uri: metadata-uri
        })
        (var-set next-credit-id (+ credit-id u1))
        (ok credit-id)
    )
)

;; Submit an audit for a carbon credit
(define-public (submit-audit
    (credit-id uint)
    (result bool)
    (notes (string-ascii 500))
    (evidence-uri (string-ascii 256)))
    (let
        (
            (audit-id (var-get next-audit-id))
            (credit (unwrap! (map-get? carbon-credits credit-id) ERR_NOT_FOUND))
            (auditor-data (unwrap! (map-get? auditors tx-sender) ERR_NOT_AUDITOR))
            (existing-audits (default-to (list) (map-get? credit-audits credit-id)))
        )
        (asserts! (get certified auditor-data) ERR_NOT_AUDITOR)
        (asserts! (is-eq (get status credit) STATUS_PENDING) ERR_INVALID_STATUS)

        ;; Create audit record
        (map-set audits audit-id {
            credit-id: credit-id,
            auditor: tx-sender,
            audit-date: stacks-block-height,
            result: result,
            notes: notes,
            evidence-uri: evidence-uri
        })

        ;; Update credit status to under audit
        (map-set carbon-credits credit-id
            (merge credit { status: STATUS_UNDER_AUDIT })
        )

        ;; Add audit-id to credit-audits list
        (map-set credit-audits credit-id
            (unwrap-panic (as-max-len? (append existing-audits audit-id) u20))
        )

        ;; Increment auditor's completed audits
        (map-set auditors tx-sender
            (merge auditor-data { audits-completed: (+ (get audits-completed auditor-data) u1) })
        )

        (var-set next-audit-id (+ audit-id u1))
        (ok audit-id)
    )
)

;; Verify a carbon credit (only contract owner can finalize verification)
(define-public (verify-credit (credit-id uint) (auditor principal))
    (let
        (
            (credit (unwrap! (map-get? carbon-credits credit-id) ERR_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status credit) STATUS_UNDER_AUDIT) ERR_INVALID_STATUS)
        (asserts! (is-some (map-get? auditors auditor)) ERR_NOT_AUDITOR)

        (ok (map-set carbon-credits credit-id
            (merge credit {
                status: STATUS_VERIFIED,
                verification-date: (some stacks-block-height),
                verified-by: (some auditor)
            })
        ))
    )
)

;; Reject a carbon credit
(define-public (reject-credit (credit-id uint))
    (let
        (
            (credit (unwrap! (map-get? carbon-credits credit-id) ERR_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status credit) STATUS_UNDER_AUDIT) ERR_INVALID_STATUS)

        (ok (map-set carbon-credits credit-id
            (merge credit { status: STATUS_REJECTED })
        ))
    )
)

;; Retire a carbon credit (can only be done by issuer on verified credits)
(define-public (retire-credit (credit-id uint))
    (let
        (
            (credit (unwrap! (map-get? carbon-credits credit-id) ERR_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender (get issuer credit)) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status credit) STATUS_VERIFIED) ERR_NOT_VERIFIED)

        (ok (map-set carbon-credits credit-id
            (merge credit { status: STATUS_RETIRED })
        ))
    )
)

;; read only functions
;;

;; Get auditor information
(define-read-only (get-auditor (auditor principal))
    (map-get? auditors auditor)
)

;; Get carbon credit details
(define-read-only (get-carbon-credit (credit-id uint))
    (map-get? carbon-credits credit-id)
)

;; Get audit details
(define-read-only (get-audit (audit-id uint))
    (map-get? audits audit-id)
)

;; Get all audits for a specific credit
(define-read-only (get-credit-audits (credit-id uint))
    (map-get? credit-audits credit-id)
)

;; Check if an address is a certified auditor
(define-read-only (is-certified-auditor (auditor principal))
    (match (map-get? auditors auditor)
        auditor-data (get certified auditor-data)
        false
    )
)

;; Get credit status
(define-read-only (get-credit-status (credit-id uint))
    (match (map-get? carbon-credits credit-id)
        credit (ok (get status credit))
        ERR_NOT_FOUND
    )
)

;; Get total credits issued by an address
(define-read-only (get-next-credit-id)
    (ok (var-get next-credit-id))
)

;; Get total audits count
(define-read-only (get-next-audit-id)
    (ok (var-get next-audit-id))
)

;; Check if credit is verified
(define-read-only (is-credit-verified (credit-id uint))
    (match (map-get? carbon-credits credit-id)
        credit (is-eq (get status credit) STATUS_VERIFIED)
        false
    )
)

;; private functions
;;
