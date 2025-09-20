;; apex-compendium-net

;; ------------------------------------------------------------
;; Core System Constants and State Variables  
;; ------------------------------------------------------------
(define-constant PROTOCOL_OWNER tx-sender)
(define-constant UNAUTHORIZED_ACCESS (err u306))
(define-constant ADMIN_PRIVILEGE_REQUIRED (err u307)) 
(define-constant OPERATION_FORBIDDEN (err u308))
(define-constant RESOURCE_NOT_EXISTS (err u301))
(define-constant INVALID_DIMENSIONS (err u304))
(define-constant AUTHENTICATION_FAILED (err u305))
(define-constant ENTRY_ALREADY_EXISTS (err u302))
(define-constant INVALID_METADATA (err u303))

(define-data-var global-artifact-index uint u0)
(define-data-var constellation-index-tracker uint u0)

;; ------------------------------------------------------------
;; Advanced Data Architecture Definitions
;; ------------------------------------------------------------

;; Primary artifact registry maintaining all creative works
(define-map quantum-artifact-vault
    {artifact-key: uint}
    {
        work-identifier: (string-ascii 64),
        artist-signature: (string-ascii 32), 
        ownership-principal: principal,
        temporal-dimension: uint,
        genesis-height: uint,
        content-classification: (string-ascii 32),
        semantic-descriptors: (list 8 (string-ascii 24))
    }
)

;; Constellation management for grouped collections
(define-map constellation-blueprint
    {constellation-key: uint}
    {
        constellation-label: (string-ascii 64),
        narrative-description: (string-ascii 256),
        architect-principal: principal, 
        thematic-genre: (string-ascii 32),
        birth-timestamp: uint,
        modification-timestamp: uint,
        member-count: uint,
        open-collaboration: bool
    }
)

;; Constellation membership tracking
(define-map constellation-membership
    {constellation-key: uint, member-principal: principal}
    {
        membership-active: bool,
        enrollment-height: uint, 
        founder-status: bool
    }
)

;; Access control matrix for artifacts
(define-map access-control-matrix
    {artifact-key: uint, accessor-principal: principal}
    {authorized-access: bool}
)

;; Historical access grant tracking
(define-map access-grant-chronicle  
    {artifact-key: uint, grantor-principal: principal, grantee-principal: principal}
    {
        authorization-height: uint,
        revocation-height: uint,
        current-validity: bool  
    }
)

;; User evaluation and rating system
(define-map community-evaluation
    {artifact-key: uint, evaluator-principal: principal}
    {
        quality-score: uint,
        commentary: (optional (string-ascii 256)),
        evaluation-timestamp: uint,
        initial-evaluation-height: uint
    }
)

;; Aggregated evaluation metrics
(define-map evaluation-aggregates
    {artifact-key: uint}
    {
        total-evaluations: uint,
        latest-evaluation-height: uint
    }
)

;; Personal curation library counters
(define-map curator-library-indices
    {curator-principal: principal}
    {latest-library-index: uint}
)

;; Personal curation collections
(define-map personal-curation-vaults
    {curator-principal: principal, vault-index: uint}
    {
        vault-title: (string-ascii 64),
        vault-synopsis: (string-ascii 128),
        creation-timestamp: uint,
        update-timestamp: uint, 
        artifact-quantity: uint,
        public-visibility: bool
    }
)

;; Library membership tracking
(define-map vault-artifact-registry
    {vault-curator: principal, vault-index: uint, artifact-key: uint}
    {
        inclusion-timestamp: uint,
        sequence-position: uint
    }
)

;; Constellation artifact associations
(define-map constellation-artifact-links
    {constellation-key: uint, artifact-key: uint}
    {
        contributor-principal: principal,
        association-timestamp: uint
    }
)

;; ------------------------------------------------------------
;; Internal Validation and Utility Functions
;; ------------------------------------------------------------

;; Validates artifact existence in quantum vault
(define-private (validate-artifact-presence (artifact-key uint))
    (is-some (map-get? quantum-artifact-vault {artifact-key: artifact-key}))
)

;; Confirms ownership privileges for specified artifact
(define-private (confirm-ownership-rights (artifact-key uint) (claimant-principal principal))
    (match (map-get? quantum-artifact-vault {artifact-key: artifact-key})
        artifact-record (is-eq (get ownership-principal artifact-record) claimant-principal)
        false
    )
)

;; Extracts temporal dimension from artifact record
(define-private (extract-temporal-value (artifact-key uint))
    (default-to u0 
        (get temporal-dimension 
            (map-get? quantum-artifact-vault {artifact-key: artifact-key})
        )
    )
)

;; Validates individual semantic descriptor compliance
(define-private (validate-descriptor-format (descriptor (string-ascii 24)))
    (and 
        (> (len descriptor) u0)
        (< (len descriptor) u25)
    )
)

;; Validates complete semantic descriptor collection
(define-private (validate-descriptor-collection (descriptors (list 8 (string-ascii 24))))
    (and
        (> (len descriptors) u0)
        (<= (len descriptors) u8)
        (is-eq (len (filter validate-descriptor-format descriptors)) (len descriptors))
    )
)

;; Retrieves most recent library index for curator
(define-private (retrieve-latest-vault-index (curator-principal principal))
    (get latest-library-index (default-to {latest-library-index: u0} 
        (map-get? curator-library-indices {curator-principal: curator-principal})))
)

;; Transforms artifact identifiers for batch processing
(define-private (transform-artifact-identifier (artifact-key uint))
    {artifact-key: artifact-key}
)

;; Associates artifacts with constellation during bulk operations
(define-private (associate-artifact-with-constellation (artifact-record {artifact-key: uint}))
    (let
        ((artifact-key (get artifact-key artifact-record)))
        (and 
            (validate-artifact-presence artifact-key)
            (map-insert constellation-artifact-links
                {constellation-key: (var-get constellation-index-tracker), artifact-key: artifact-key}
                {
                    contributor-principal: tx-sender,
                    association-timestamp: block-height
                }
            )
        )
    )
)

;; ------------------------------------------------------------
;; Core Public Interface Functions
;; ------------------------------------------------------------

;; Registers new creative artifact in quantum vault
(define-public (inscribe-creative-artifact 
        (work-identifier (string-ascii 64))
        (artist-signature (string-ascii 32))
        (temporal-dimension uint)
        (content-classification (string-ascii 32))
        (semantic-descriptors (list 8 (string-ascii 24)))
    )
    (let
        ((fresh-artifact-key (+ (var-get global-artifact-index) u1)))

        ;; Comprehensive input validation protocols
        (asserts! (and (> (len work-identifier) u0) (< (len work-identifier) u65)) INVALID_METADATA)
        (asserts! (and (> (len artist-signature) u0) (< (len artist-signature) u33)) INVALID_METADATA)
        (asserts! (and (> temporal-dimension u0) (< temporal-dimension u10000)) INVALID_DIMENSIONS)
        (asserts! (and (> (len content-classification) u0) (< (len content-classification) u33)) INVALID_METADATA)
        (asserts! (validate-descriptor-collection semantic-descriptors) INVALID_METADATA)

        ;; Inscribe artifact into quantum vault
        (map-insert quantum-artifact-vault
            {artifact-key: fresh-artifact-key}
            {
                work-identifier: work-identifier,
                artist-signature: artist-signature,
                ownership-principal: tx-sender,
                temporal-dimension: temporal-dimension,
                genesis-height: block-height,
                content-classification: content-classification,
                semantic-descriptors: semantic-descriptors
            }
        )

        ;; Initialize access control for artifact owner
        (map-insert access-control-matrix
            {artifact-key: fresh-artifact-key, accessor-principal: tx-sender}
            {authorized-access: true}
        )

        ;; Advance global index and return new identifier
        (var-set global-artifact-index fresh-artifact-key)
        (ok fresh-artifact-key)
    )
)

;; Removes artifact from quantum vault permanently
(define-public (dissolve-archived-artifact (artifact-key uint))
    (let
        ((artifact-record (unwrap! (map-get? quantum-artifact-vault {artifact-key: artifact-key}) RESOURCE_NOT_EXISTS)))

        ;; Validation protocols
        (asserts! (validate-artifact-presence artifact-key) RESOURCE_NOT_EXISTS)
        (asserts! (is-eq (get ownership-principal artifact-record) tx-sender) AUTHENTICATION_FAILED)

        ;; Complete artifact dissolution process
        (map-delete quantum-artifact-vault {artifact-key: artifact-key})
        (map-delete access-control-matrix {artifact-key: artifact-key, accessor-principal: tx-sender})
        (ok true)
    )
)

;; Transfers artifact ownership to designated principal
(define-public (migrate-artifact-ownership (artifact-key uint) (successor-principal principal))
    (let
        ((artifact-record (unwrap! (map-get? quantum-artifact-vault {artifact-key: artifact-key}) RESOURCE_NOT_EXISTS)))

        ;; Validation protocols
        (asserts! (validate-artifact-presence artifact-key) RESOURCE_NOT_EXISTS)
        (asserts! (is-eq (get ownership-principal artifact-record) tx-sender) AUTHENTICATION_FAILED)

        ;; Execute ownership migration
        (map-set quantum-artifact-vault
            {artifact-key: artifact-key}
            (merge artifact-record {ownership-principal: successor-principal})
        )
        (ok true)
    )
)

;; Updates artifact metadata and properties
(define-public (modify-artifact-attributes 
        (artifact-key uint) 
        (revised-identifier (string-ascii 64)) 
        (revised-temporal-dimension uint) 
        (revised-classification (string-ascii 32)) 
        (revised-descriptors (list 8 (string-ascii 24)))
    )
    (let
        ((artifact-record (unwrap! (map-get? quantum-artifact-vault {artifact-key: artifact-key}) RESOURCE_NOT_EXISTS)))

        ;; Validation protocols
        (asserts! (validate-artifact-presence artifact-key) RESOURCE_NOT_EXISTS)
        (asserts! (is-eq (get ownership-principal artifact-record) tx-sender) AUTHENTICATION_FAILED)
        (asserts! (and (> (len revised-identifier) u0) (< (len revised-identifier) u65)) INVALID_METADATA)
        (asserts! (and (> revised-temporal-dimension u0) (< revised-temporal-dimension u10000)) INVALID_DIMENSIONS)
        (asserts! (and (> (len revised-classification) u0) (< (len revised-classification) u33)) INVALID_METADATA)
        (asserts! (validate-descriptor-collection revised-descriptors) INVALID_METADATA)

        ;; Apply attribute modifications
        (map-set quantum-artifact-vault
            {artifact-key: artifact-key}
            (merge artifact-record {
                work-identifier: revised-identifier,
                temporal-dimension: revised-temporal-dimension,
                content-classification: revised-classification,
                semantic-descriptors: revised-descriptors
            })
        )
        (ok true)
    )
)

;; Incorporates artifact into personal curation vault
(define-public (incorporate-into-curation-vault 
        (vault-index uint)
        (artifact-key uint)
    )
    (let
        ((vault-record (unwrap! (map-get? personal-curation-vaults {curator-principal: tx-sender, vault-index: vault-index}) RESOURCE_NOT_EXISTS))
         (artifact-record (unwrap! (map-get? quantum-artifact-vault {artifact-key: artifact-key}) RESOURCE_NOT_EXISTS))
         (access-status (default-to {authorized-access: false} (map-get? access-control-matrix {artifact-key: artifact-key, accessor-principal: tx-sender}))))

        ;; Validation protocols
        (asserts! (validate-artifact-presence artifact-key) RESOURCE_NOT_EXISTS)
        (asserts! (or 
                    (is-eq (get ownership-principal artifact-record) tx-sender)
                    (get authorized-access access-status)
                  ) 
                UNAUTHORIZED_ACCESS)

        ;; Prevent duplicate incorporations
        (asserts! (is-none (map-get? vault-artifact-registry {vault-curator: tx-sender, vault-index: vault-index, artifact-key: artifact-key})) 
                 ENTRY_ALREADY_EXISTS)

        (ok true)
    )
)

;; Authorizes access privileges for specified artifact
(define-public (authorize-artifact-access 
        (artifact-key uint)
        (beneficiary-principal principal)
    )
    (let
        ((artifact-record (unwrap! (map-get? quantum-artifact-vault {artifact-key: artifact-key}) RESOURCE_NOT_EXISTS)))

        ;; Validation protocols
        (asserts! (validate-artifact-presence artifact-key) RESOURCE_NOT_EXISTS)
        (asserts! (is-eq (get ownership-principal artifact-record) tx-sender) AUTHENTICATION_FAILED)
        (asserts! (not (is-eq tx-sender beneficiary-principal)) INVALID_METADATA)

        ;; Prevent duplicate authorizations
        (asserts! (is-none (map-get? access-control-matrix {artifact-key: artifact-key, accessor-principal: beneficiary-principal})) 
                 ENTRY_ALREADY_EXISTS)

        ;; Grant access authorization
        (map-insert access-control-matrix
            {artifact-key: artifact-key, accessor-principal: beneficiary-principal}
            {authorized-access: true}
        )

        ;; Document authorization in chronicle
        (map-insert access-grant-chronicle
            {artifact-key: artifact-key, grantor-principal: tx-sender, grantee-principal: beneficiary-principal}
            {
                authorization-height: block-height,
                revocation-height: u0,
                current-validity: true
            }
        )

        (ok true)
    )
)

;; Revokes previously granted access privileges
(define-public (revoke-artifact-authorization 
        (artifact-key uint)
        (target-principal principal)
    )
    (let
        ((artifact-record (unwrap! (map-get? quantum-artifact-vault {artifact-key: artifact-key}) RESOURCE_NOT_EXISTS))
         (grant-record (unwrap! (map-get? access-grant-chronicle {artifact-key: artifact-key, grantor-principal: tx-sender, grantee-principal: target-principal}) RESOURCE_NOT_EXISTS)))

        ;; Validation protocols
        (asserts! (validate-artifact-presence artifact-key) RESOURCE_NOT_EXISTS)
        (asserts! (is-eq (get ownership-principal artifact-record) tx-sender) AUTHENTICATION_FAILED)
        (asserts! (get current-validity grant-record) UNAUTHORIZED_ACCESS)

        (ok true)
    )
)

;; Submits community evaluation for artifact
(define-public (contribute-artifact-evaluation 
        (artifact-key uint)
        (quality-assessment uint)
        (evaluation-commentary (optional (string-ascii 256)))
    )
    (let
        ((artifact-record (unwrap! (map-get? quantum-artifact-vault {artifact-key: artifact-key}) RESOURCE_NOT_EXISTS))
         (access-status (default-to {authorized-access: false} (map-get? access-control-matrix {artifact-key: artifact-key, accessor-principal: tx-sender})))
         (prior-evaluation (map-get? community-evaluation {artifact-key: artifact-key, evaluator-principal: tx-sender})))

        ;; Validation protocols
        (asserts! (validate-artifact-presence artifact-key) RESOURCE_NOT_EXISTS)
        (asserts! (or 
                    (is-eq (get ownership-principal artifact-record) tx-sender)
                    (get authorized-access access-status)
                  ) 
                UNAUTHORIZED_ACCESS)
        (asserts! (and (>= quality-assessment u1) (<= quality-assessment u5)) INVALID_METADATA)

        ;; Validate commentary length when provided
        (if (is-some evaluation-commentary)
            (asserts! (and 
                        (> (len (default-to "" evaluation-commentary)) u0) 
                        (< (len (default-to "" evaluation-commentary)) u257)
                      ) 
                    INVALID_METADATA)
            true
        )

        ;; Store or update evaluation
        (if (is-some prior-evaluation)
            ;; Update existing evaluation
            (map-set community-evaluation
                {artifact-key: artifact-key, evaluator-principal: tx-sender}
                {
                    quality-score: quality-assessment,
                    commentary: evaluation-commentary,
                    evaluation-timestamp: block-height,
                    initial-evaluation-height: (get initial-evaluation-height (unwrap! prior-evaluation RESOURCE_NOT_EXISTS))
                }
            )
            ;; Create new evaluation
            (map-insert community-evaluation
                {artifact-key: artifact-key, evaluator-principal: tx-sender}
                {
                    quality-score: quality-assessment,
                    commentary: evaluation-commentary,
                    evaluation-timestamp: block-height,
                    initial-evaluation-height: block-height
                }
            )
        )

        ;; Update aggregated evaluation metrics
        (match (map-get? evaluation-aggregates {artifact-key: artifact-key})
            current-metrics (map-set evaluation-aggregates
                {artifact-key: artifact-key}
                (merge current-metrics {
                    total-evaluations: (if (is-some prior-evaluation) 
                                          (get total-evaluations current-metrics) 
                                          (+ (get total-evaluations current-metrics) u1)),
                    latest-evaluation-height: block-height
                })
            )
            (map-insert evaluation-aggregates
                {artifact-key: artifact-key}
                {
                    total-evaluations: u1,
                    latest-evaluation-height: block-height
                }
            )
        )

        (ok true)
    )
)

;; Establishes thematic constellation of artifacts
(define-public (orchestrate-thematic-constellation
        (constellation-label (string-ascii 64))
        (narrative-description (string-ascii 256))
        (thematic-genre (string-ascii 32))
        (founding-artifacts (list 20 uint))
        (collaborative-framework bool)
    )
    (let
        ((fresh-constellation-key (+ (var-get constellation-index-tracker) u1))
         (verified-artifacts (filter validate-artifact-presence founding-artifacts)))

        ;; Validation protocols
        (asserts! (and (> (len constellation-label) u0) (< (len constellation-label) u65)) INVALID_METADATA)
        (asserts! (and (> (len narrative-description) u0) (< (len narrative-description) u257)) INVALID_METADATA)
        (asserts! (and (> (len thematic-genre) u0) (< (len thematic-genre) u33)) INVALID_METADATA)

        ;; Establish founding membership
        (map-insert constellation-membership
            {constellation-key: fresh-constellation-key, member-principal: tx-sender}
            {
                membership-active: true,
                enrollment-height: block-height,
                founder-status: true
            }
        )

        ;; Associate verified artifacts with constellation
        (map associate-artifact-with-constellation (map transform-artifact-identifier verified-artifacts))

        ;; Advance constellation index
        (var-set constellation-index-tracker fresh-constellation-key)

        (ok fresh-constellation-key)
    )
)

