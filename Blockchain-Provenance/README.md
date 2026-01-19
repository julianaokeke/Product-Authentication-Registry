# Supply Chain Transparency Protocol

## Overview

The Supply Chain Transparency Protocol is a blockchain-based smart contract system built on Stacks/Clarity that provides complete visibility and traceability across supply chains. The protocol enables immutable tracking of materials from raw sourcing through final delivery, with comprehensive audit trails, quality certifications, and custody verification.

## Key Features

- **End-to-End Material Tracking**: Track materials through six distinct lifecycle stages from sourcing to delivery
- **Immutable Audit Trails**: Complete history of all material events and state changes
- **Custody Management**: Transparent chain of custody with verified transfers between authorized participants
- **Quality Certification**: Attach and verify quality standards and certifications to materials
- **Environmental Monitoring**: Track storage conditions including temperature and humidity
- **Batch Tracking**: Link materials to production batches with expiration management
- **Participant Authorization**: Role-based access control for supply chain participants

## Lifecycle Stages

Materials progress through the following stages:

1. **Sourced** (Stage 1): Initial registration and sourcing
2. **In Transit** (Stage 2): Material in transportation
3. **Processed** (Stage 3): Material undergoing processing
4. **Manufactured** (Stage 4): Material transformed into products
5. **Distributed** (Stage 5): Products in distribution network
6. **Delivered** (Stage 6): Final delivery completed

## Core Functions

### Participant Management

**register-supply-chain-participant**
Registers a new authorized participant in the supply chain network.

Parameters:
- participant-address: Principal address of the participant
- organization-name: Name of the organization (max 64 chars)
- participant-role: Role in supply chain (max 32 chars)
- operational-facility-location: Physical facility location (max 128 chars)
- participant-certifications: List of up to 5 certification identifiers

Only callable by contract administrator.

**revoke-participant-authorization**
Deactivates a participant's authorization.

Parameters:
- participant-address: Principal address to revoke

Only callable by contract administrator.

### Material Tracking

**create-material-record**
Creates a new material record with initial tracking information.

Parameters:
- material-identifier: Unique material ID (max 64 chars)
- source-location: Origin location (max 128 chars)
- material-quantity: Initial quantity (must be >= 1)
- measurement-unit: Unit of measurement (max 32 chars)
- quality-certifications: List of up to 10 certification IDs
- physical-location: Current physical location (max 128 chars)
- production-batch-identifier: Batch ID (max 32 chars)
- storage-temperature: Optional temperature in Celsius (-1000 to 1000)
- storage-humidity: Optional humidity percentage (0-100)
- expiration-block-height: Optional expiration block number

**advance-material-lifecycle-stage**
Moves a material to the next lifecycle stage.

Parameters:
- material-identifier: Material ID
- proposed-lifecycle-stage: New stage number (1-6)
- updated-physical-location: New location
- event-description: Description of stage change (max 256 chars)
- storage-temperature: Optional updated temperature
- storage-humidity: Optional updated humidity

**execute-custody-transfer**
Transfers custody of a material to another authorized participant.

Parameters:
- material-identifier: Material ID
- receiving-party-address: New custody holder's address
- transfer-physical-location: Transfer location
- transfer-description: Description of transfer (max 256 chars)

**adjust-material-quantity**
Adjusts the quantity of a material (for consumption or replenishment).

Parameters:
- material-identifier: Material ID
- quantity-change-amount: Signed integer for quantity change
- adjustment-justification: Reason for adjustment (max 128 chars)
- adjustment-location: Location of adjustment

### Quality Management

**attach-quality-certification**
Attaches a quality certification to a material.

Parameters:
- material-identifier: Material ID
- standard-identifier: Quality standard ID (max 32 chars)
- certification-document-hash: Document hash (max 64 chars)
- certification-expiration-block: Optional expiration block

**define-quality-standard**
Defines a new quality standard specification.

Parameters:
- standard-identifier: Unique standard ID (max 32 chars)
- standard-name: Standard name (max 64 chars)
- standard-description: Description (max 256 chars)
- compliance-requirements: List of up to 10 requirement descriptions

## Read-Only Functions

**fetch-material-details**
Retrieves complete information about a material.

**fetch-audit-trail-event**
Retrieves a specific event from a material's history.

**fetch-total-event-count**
Returns the total number of events recorded for a material.

**fetch-participant-details**
Retrieves registration information for a participant.

**verify-participant-authorization**
Checks if a participant is authorized and active.

**fetch-quality-standard-details**
Retrieves quality standard specifications.

**fetch-material-certification**
Retrieves certification details for a specific material and standard.

**validate-material-provenance**
Returns provenance information for authenticity verification.

**query-materials-by-lifecycle-stage**
Queries materials currently at a specific lifecycle stage.

## Data Structures

### Material Record
- source-location: Origin of material
- initial-supplier: First party in chain
- custody-holder: Current custody holder
- current-lifecycle-stage: Current stage (1-6)
- material-quantity: Current quantity
- measurement-unit: Unit of measure
- most-recent-update-block: Last update block
- quality-certifications: List of certifications
- physical-location: Current location
- storage-temperature: Storage temperature
- storage-humidity: Storage humidity
- production-batch-identifier: Production batch
- expiration-block-height: Expiration block

### Event History Record
- operation-type: Type of operation performed
- responsible-party: Party executing operation
- block-timestamp: Block height of event
- event-location: Location of event
- event-description: Event description
- prior-custody-holder: Previous custody holder (if applicable)
- quantity-adjustment: Quantity change (if applicable)

### Participant Record
- organization-name: Organization name
- participant-role: Supply chain role
- authorizing-party: Who authorized participation
- registration-block-height: Registration block
- operational-facility-location: Facility location
- participant-certifications: Participant certifications
- active-status: Authorization status

## Error Codes

- ERR-UNAUTHORIZED-ACCESS (100): Caller not authorized
- ERR-MATERIAL-NOT-FOUND (101): Material does not exist
- ERR-INVALID-STAGE-TRANSITION (102): Invalid lifecycle progression
- ERR-INVALID-PARTICIPANT (103): Invalid participant data
- ERR-DUPLICATE-ENTRY (104): Record already exists
- ERR-INVALID-LOCATION (105): Invalid location format
- ERR-INVALID-TIMESTAMP (106): Invalid timestamp
- ERR-INVALID-QUANTITY (107): Invalid quantity value
- ERR-PARTICIPANT-NOT-FOUND (108): Participant not registered
- ERR-INVALID-CERTIFICATION (109): Invalid certification data
- ERR-MATERIAL-ALREADY-PROCESSED (110): Material already processed
- ERR-INVALID-INPUT (111): Invalid input parameter

## Usage Guidelines

1. **Initial Setup**: Contract administrator must register all supply chain participants before they can interact with materials.

2. **Material Creation**: Authorized participants create material records when materials enter the supply chain.

3. **Lifecycle Progression**: Materials must progress through stages sequentially. Skipping stages or moving backwards is not allowed.

4. **Custody Transfers**: Only the current custody holder can transfer custody to another authorized participant.

5. **Quality Certifications**: Define quality standards before attaching certifications to materials.

6. **Audit Trail**: All operations automatically create audit trail entries for complete traceability.