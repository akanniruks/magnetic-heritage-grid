;; magnetic-heritage-grid
;; Immutable ledger system for preserving and managing digital artifacts

;; =====================================================
;; Genesis Configuration and Protocol Constants
;; =====================================================
(define-constant PROTOCOL-ARCHITECT tx-sender)
(define-constant ARTIFACT-MISSING-ERROR (err u401))
(define-constant DUPLICATE-ENTRY-ERROR (err u402))
(define-constant INVALID-PARAMETER-ERROR (err u403))
(define-constant BOUNDARY-VIOLATION-ERROR (err u404))
(define-constant AUTHENTICATION-FAILURE-ERROR (err u405))
(define-constant UNAUTHORIZED-ACCESS-ERROR (err u406))
(define-constant INSUFFICIENT-PRIVILEGES-ERROR (err u407))
(define-constant FORBIDDEN-OPERATION-ERROR (err u408))

;; =====================================================
;; Protocol State Trackers and Sequence Generators
;; =====================================================
(define-data-var compilation-sequence-tracker uint u0)    
(define-data-var artifact-sequence-tracker uint u0)   

;; =====================================================
;; Fundamental Registry Architecture
;; =====================================================

;; Digital artifact preservation vault - primary content registry
(define-map artifact-preservation-vault
    {artifact-sequence: uint}  
    {
        content-descriptor: (string-ascii 64),     
        originator-identity: (string-ascii 32),   
        custody-guardian: principal,              
        temporal-span: uint,                      
        inception-altitude: uint,                 
        genre-classification: (string-ascii 32), 
        metadata-descriptors: (list 8 (string-ascii 24))  
    }
)

;; Access authorization matrix for content distribution
(define-map distribution-authorization-matrix
    {content-sequence: uint, authorized-entity: principal}  
    {authorization-status: bool}  
)

;; Curated compilation registry for thematic collections
(define-map compilation-preservation-registry
    {compilation-sequence: uint}  
    {
        compilation-identifier: (string-ascii 64),    
        compilation-synopsis: (string-ascii 256),     
        compilation-orchestrator: principal,          
        thematic-essence: (string-ascii 32),          
        genesis-altitude: uint,                       
        modification-altitude: uint,                  
        contained-artifacts: uint,                    
        collaborative-access: bool                    
    }
)

;; Compilation contributor authentication registry
(define-map compilation-contributor-authentication
    {compilation-sequence: uint, contributor-identity: principal}  
    {
        participation-status: bool,    
        enrollment-altitude: uint,     
        orchestrator-privilege: bool   
    }
)

;; Content inclusion mapping within compilations
(define-map compilation-content-inclusion
    {compilation-sequence: uint, content-sequence: uint}  
    {
        inclusion-contributor: principal, 
        inclusion-altitude: uint         
    }
)

;; Individual curation vault system
(define-map individual-curation-vault
    {vault-owner: principal, vault-sequence: uint}  
    {
        vault-designation: (string-ascii 64),       
        vault-narrative: (string-ascii 128),        
        establishment-altitude: uint,               
        revision-altitude: uint,                    
        contained-content: uint,                    
        visibility-configuration: bool              
    }
)

;; Content placement within individual vaults
(define-map vault-content-placement
    {curator-identity: principal, vault-sequence: uint, content-sequence: uint}  
    {
        placement-altitude: uint,  
        sequential-ordering: uint  
    }
)

;; Curator vault sequence management
(define-map curator-sequence-management
    {curator-identity: principal}  
    {subsequent-vault-sequence: uint}  
)

;; Authorization transaction historical record
(define-map authorization-transaction-log
    {content-sequence: uint, authorization-grantor: principal, authorization-recipient: principal}  
    {
        authorization-altitude: uint,   
        revocation-altitude: uint,      
        current-validity: bool          
    }
)

;; Content evaluation and feedback system
(define-map content-evaluation-system
    {content-sequence: uint, evaluator-identity: principal}  
    {
        evaluation-score: uint,                       
        evaluation-commentary: (optional (string-ascii 256)), 
        modification-altitude: uint,                  
        initial-evaluation-altitude: uint             
    }
)

;; Evaluation metrics aggregation framework
(define-map evaluation-metrics-aggregation
    {content-sequence: uint}  
    {
        total-evaluations: uint,     
        recent-evaluation-altitude: uint  
    }
)

;; =====================================================
;; Internal Verification and Validation Utilities
;; =====================================================

;; Confirms presence of artifact in preservation system
(define-private (confirm-artifact-presence (content-sequence uint))
    (is-some (map-get? artifact-preservation-vault {artifact-sequence: content-sequence}))
)

;; Retrieves temporal characteristics of preserved content
(define-private (extract-temporal-span (content-sequence uint))
    (default-to u0 
        (get temporal-span 
            (map-get? artifact-preservation-vault {artifact-sequence: content-sequence})
        )
    )
)

;; Validates descriptor format compliance
(define-private (validate-descriptor-format (descriptor (string-ascii 24)))
    (and 
        (> (len descriptor) u0)
        (< (len descriptor) u25)
    )
)

;; Validates descriptor collection against protocol standards
(define-private (validate-descriptor-collection (descriptors (list 8 (string-ascii 24))))
    (and
        (> (len descriptors) u0)
        (<= (len descriptors) u8)
        (is-eq (len (filter validate-descriptor-format descriptors)) (len descriptors))
    )
)

;; Authenticates custody privileges for specific content
(define-private (authenticate-custody-privileges (content-sequence uint) (claimed-guardian principal))
    (match (map-get? artifact-preservation-vault {artifact-sequence: content-sequence})
        content-data (is-eq (get custody-guardian content-data) claimed-guardian)
        false
    )
)

;; Determines subsequent vault identifier for curator
(define-private (determine-subsequent-vault-identifier (curator-identity principal))
    (get subsequent-vault-sequence (default-to {subsequent-vault-sequence: u0} 
        (map-get? curator-sequence-management {curator-identity: curator-identity})))
)

;; =====================================================
;; Primary Protocol Interface Functions
;; =====================================================

;; Archives new digital artifact into preservation system
(define-public (archive-digital-artifact 
        (content-descriptor (string-ascii 64))
        (originator-identity (string-ascii 32))
        (temporal-span uint)
        (genre-classification (string-ascii 32))
        (metadata-descriptors (list 8 (string-ascii 24)))
    )
    (let
        ((fresh-artifact-sequence (+ (var-get artifact-sequence-tracker) u1)))

        ;; Parameter validation protocols
        (asserts! (and (> (len content-descriptor) u0) (< (len content-descriptor) u65)) INVALID-PARAMETER-ERROR)
        (asserts! (and (> (len originator-identity) u0) (< (len originator-identity) u33)) INVALID-PARAMETER-ERROR)
        (asserts! (and (> temporal-span u0) (< temporal-span u10000)) BOUNDARY-VIOLATION-ERROR)
        (asserts! (and (> (len genre-classification) u0) (< (len genre-classification) u33)) INVALID-PARAMETER-ERROR)
        (asserts! (validate-descriptor-collection metadata-descriptors) INVALID-PARAMETER-ERROR)

        ;; Establish artifact record in preservation vault
        (map-insert artifact-preservation-vault
            {artifact-sequence: fresh-artifact-sequence}
            {
                content-descriptor: content-descriptor,
                originator-identity: originator-identity,
                custody-guardian: tx-sender,
                temporal-span: temporal-span,
                inception-altitude: block-height,
                genre-classification: genre-classification,
                metadata-descriptors: metadata-descriptors
            }
        )

        ;; Initialize distribution authorization for originator
        (map-insert distribution-authorization-matrix
            {content-sequence: fresh-artifact-sequence, authorized-entity: tx-sender}
            {authorization-status: true}
        )

        ;; Advance sequence tracker and return identifier
        (var-set artifact-sequence-tracker fresh-artifact-sequence)
        (ok fresh-artifact-sequence)
    )
)

;; Submits comprehensive content evaluation
(define-public (submit-comprehensive-evaluation 
        (content-sequence uint)
        (evaluation-score uint)
        (evaluation-commentary (optional (string-ascii 256)))
    )
    (let
        ((content-data (unwrap! (map-get? artifact-preservation-vault {artifact-sequence: content-sequence}) ARTIFACT-MISSING-ERROR))
         (authorization-status (default-to {authorization-status: false} (map-get? distribution-authorization-matrix {content-sequence: content-sequence, authorized-entity: tx-sender})))
         (previous-evaluation (map-get? content-evaluation-system {content-sequence: content-sequence, evaluator-identity: tx-sender})))

        ;; Authorization validation protocols
        (asserts! (confirm-artifact-presence content-sequence) ARTIFACT-MISSING-ERROR)
        (asserts! (or 
                    (is-eq (get custody-guardian content-data) tx-sender)
                    (get authorization-status authorization-status)
                  ) 
                UNAUTHORIZED-ACCESS-ERROR)
        (asserts! (and (>= evaluation-score u1) (<= evaluation-score u5)) INVALID-PARAMETER-ERROR)

        ;; Commentary length validation when provided
        (if (is-some evaluation-commentary)
            (asserts! (and 
                        (> (len (default-to "" evaluation-commentary)) u0) 
                        (< (len (default-to "" evaluation-commentary)) u257)
                      ) 
                    INVALID-PARAMETER-ERROR)
            true
        )

        ;; Process evaluation submission or update
        (if (is-some previous-evaluation)
            ;; Modify existing evaluation record
            (map-set content-evaluation-system
                {content-sequence: content-sequence, evaluator-identity: tx-sender}
                {
                    evaluation-score: evaluation-score,
                    evaluation-commentary: evaluation-commentary,
                    modification-altitude: block-height,
                    initial-evaluation-altitude: (get initial-evaluation-altitude (unwrap! previous-evaluation ARTIFACT-MISSING-ERROR))
                }
            )
            ;; Establish new evaluation record
            (map-insert content-evaluation-system
                {content-sequence: content-sequence, evaluator-identity: tx-sender}
                {
                    evaluation-score: evaluation-score,
                    evaluation-commentary: evaluation-commentary,
                    modification-altitude: block-height,
                    initial-evaluation-altitude: block-height
                }
            )
        )

        ;; Refresh aggregation metrics
        (match (map-get? evaluation-metrics-aggregation {content-sequence: content-sequence})
            current-metrics (map-set evaluation-metrics-aggregation
                {content-sequence: content-sequence}
                (merge current-metrics {
                    total-evaluations: (if (is-some previous-evaluation) 
                                      (get total-evaluations current-metrics) 
                                      (+ (get total-evaluations current-metrics) u1)),
                    recent-evaluation-altitude: block-height
                })
            )
            (map-insert evaluation-metrics-aggregation
                {content-sequence: content-sequence}
                {
                    total-evaluations: u1,
                    recent-evaluation-altitude: block-height
                }
            )
        )

        (ok true)
    )
)

;; Eliminates artifact from preservation system
(define-public (eliminate-preserved-artifact (content-sequence uint))
    (let
        ((content-data (unwrap! (map-get? artifact-preservation-vault {artifact-sequence: content-sequence}) ARTIFACT-MISSING-ERROR)))

        ;; Authorization validation protocols
        (asserts! (confirm-artifact-presence content-sequence) ARTIFACT-MISSING-ERROR)
        (asserts! (is-eq (get custody-guardian content-data) tx-sender) AUTHENTICATION-FAILURE-ERROR)

        ;; Purge artifact records from system
        (map-delete artifact-preservation-vault {artifact-sequence: content-sequence})
        (map-delete distribution-authorization-matrix {content-sequence: content-sequence, authorized-entity: tx-sender})
        (ok true)
    )
)

;; Transfers custody privileges to designated successor
(define-public (transfer-custody-privileges (content-sequence uint) (successor-guardian principal))
    (let
        ((content-data (unwrap! (map-get? artifact-preservation-vault {artifact-sequence: content-sequence}) ARTIFACT-MISSING-ERROR)))

        ;; Authorization validation protocols
        (asserts! (confirm-artifact-presence content-sequence) ARTIFACT-MISSING-ERROR)
        (asserts! (is-eq (get custody-guardian content-data) tx-sender) AUTHENTICATION-FAILURE-ERROR)

        ;; Execute custody transfer operation
        (map-set artifact-preservation-vault
            {artifact-sequence: content-sequence}
            (merge content-data {custody-guardian: successor-guardian})
        )
        (ok true)
    )
)

;; Modifies existing artifact metadata parameters
(define-public (modify-artifact-metadata 
        (content-sequence uint) 
        (revised-descriptor (string-ascii 64)) 
        (revised-temporal-span uint) 
        (revised-classification (string-ascii 32)) 
        (revised-descriptors (list 8 (string-ascii 24)))
    )
    (let
        ((content-data (unwrap! (map-get? artifact-preservation-vault {artifact-sequence: content-sequence}) ARTIFACT-MISSING-ERROR)))

        ;; Authorization and parameter validation
        (asserts! (confirm-artifact-presence content-sequence) ARTIFACT-MISSING-ERROR)
        (asserts! (is-eq (get custody-guardian content-data) tx-sender) AUTHENTICATION-FAILURE-ERROR)
        (asserts! (and (> (len revised-descriptor) u0) (< (len revised-descriptor) u65)) INVALID-PARAMETER-ERROR)
        (asserts! (and (> revised-temporal-span u0) (< revised-temporal-span u10000)) BOUNDARY-VIOLATION-ERROR)
        (asserts! (and (> (len revised-classification) u0) (< (len revised-classification) u33)) INVALID-PARAMETER-ERROR)
        (asserts! (validate-descriptor-collection revised-descriptors) INVALID-PARAMETER-ERROR)

        ;; Apply metadata modifications
        (map-set artifact-preservation-vault
            {artifact-sequence: content-sequence}
            (merge content-data {
                content-descriptor: revised-descriptor,
                temporal-span: revised-temporal-span,
                genre-classification: revised-classification,
                metadata-descriptors: revised-descriptors
            })
        )
        (ok true)
    )
)

;; Incorporates content into individual curation vault
(define-public (incorporate-into-curation-vault 
        (vault-sequence uint)
        (content-sequence uint)
    )
    (let
        ((vault-data (unwrap! (map-get? individual-curation-vault {vault-owner: tx-sender, vault-sequence: vault-sequence}) ARTIFACT-MISSING-ERROR))
         (content-data (unwrap! (map-get? artifact-preservation-vault {artifact-sequence: content-sequence}) ARTIFACT-MISSING-ERROR))
         (authorization-status (default-to {authorization-status: false} (map-get? distribution-authorization-matrix {content-sequence: content-sequence, authorized-entity: tx-sender}))))

        ;; Comprehensive authorization validation
        (asserts! (confirm-artifact-presence content-sequence) ARTIFACT-MISSING-ERROR)
        (asserts! (or 
                    (is-eq (get custody-guardian content-data) tx-sender)
                    (get authorization-status authorization-status)
                  ) 
                UNAUTHORIZED-ACCESS-ERROR)

        ;; Duplicate prevention mechanism
        (asserts! (is-none (map-get? vault-content-placement {curator-identity: tx-sender, vault-sequence: vault-sequence, content-sequence: content-sequence})) 
                 DUPLICATE-ENTRY-ERROR)

        (ok true)
    )
)

;; Establishes distribution authorization for content access
(define-public (establish-distribution-authorization 
        (content-sequence uint)
        (authorized-entity principal)
    )
    (let
        ((content-data (unwrap! (map-get? artifact-preservation-vault {artifact-sequence: content-sequence}) ARTIFACT-MISSING-ERROR)))

        ;; Authorization validation protocols
        (asserts! (confirm-artifact-presence content-sequence) ARTIFACT-MISSING-ERROR)
        (asserts! (is-eq (get custody-guardian content-data) tx-sender) AUTHENTICATION-FAILURE-ERROR)
        (asserts! (not (is-eq tx-sender authorized-entity)) INVALID-PARAMETER-ERROR)

        ;; Duplicate authorization prevention
        (asserts! (is-none (map-get? distribution-authorization-matrix {content-sequence: content-sequence, authorized-entity: authorized-entity})) 
                 DUPLICATE-ENTRY-ERROR)

        ;; Create authorization record
        (map-insert distribution-authorization-matrix
            {content-sequence: content-sequence, authorized-entity: authorized-entity}
            {authorization-status: true}
        )

        ;; Document transaction in historical log
        (map-insert authorization-transaction-log
            {content-sequence: content-sequence, authorization-grantor: tx-sender, authorization-recipient: authorized-entity}
            {
                authorization-altitude: block-height,
                revocation-altitude: u0,
                current-validity: true
            }
        )

        (ok true)
    )
)

;; Revokes previously established distribution authorization
(define-public (revoke-distribution-authorization 
        (content-sequence uint)
        (authorized-entity principal)
    )
    (let
        ((content-data (unwrap! (map-get? artifact-preservation-vault {artifact-sequence: content-sequence}) ARTIFACT-MISSING-ERROR))
         (authorization-record (unwrap! (map-get? authorization-transaction-log {content-sequence: content-sequence, authorization-grantor: tx-sender, authorization-recipient: authorized-entity}) ARTIFACT-MISSING-ERROR)))

        ;; Authorization and validity validation
        (asserts! (confirm-artifact-presence content-sequence) ARTIFACT-MISSING-ERROR)
        (asserts! (is-eq (get custody-guardian content-data) tx-sender) AUTHENTICATION-FAILURE-ERROR)
        (asserts! (get current-validity authorization-record) UNAUTHORIZED-ACCESS-ERROR)

        (ok true)
    )
)

