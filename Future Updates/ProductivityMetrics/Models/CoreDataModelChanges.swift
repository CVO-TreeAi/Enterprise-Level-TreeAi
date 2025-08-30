/*
 CoreData Model Changes for Productivity Metrics
 ==============================================
 
 The following changes need to be made to the CoreData model to support the productivity metrics feature:
 
 1. TimeEntry Entity Additions:
    - acresCleared: Double (default: 0.0)
    - dbhPackage: String (optional) - Stores the DBH package size for forestry mulching
    - conditionsNotes: String (optional) - Additional context about site conditions
 
 2. ProjectTask Entity Additions:
    - dbhPackage: Double (default: 0.0) - DBH package size for this task
    - acres: Double (default: 0.0) - Acreage for this task
    - isProduction: Boolean (default: false) - Whether this is a production task vs overhead
 
 3. Proposal Entity Additions:
    - estimatedLabor: Double (default: 0.0) - Estimated labor hours
    - estimatedLaborCost: Double (default: 0.0)
    - estimatedEquipmentCost: Double (default: 0.0)
    - estimatedTotalCost: Double (default: 0.0)
 
 4. Project Entity Additions:
    - (No new additions needed, existing fields will be used)
 
 5. BusinessSettings Entity Additions:
    - defaultLaborRate: Double (default: 75.0) - Default hourly rate for labor cost calculations
    - defaultEquipmentRate: Double (default: 50.0) - Default hourly rate for equipment cost calculations
 
 Implementation Steps:
 -------------------
 
 1. Open the TreeAI.xcdatamodeld file
 
 2. Add the new attributes to each entity as specified above
 
 3. Generate NSManagedObject subclass files if needed
 
 4. Update any fetch requests or UI code that might be affected by model changes
 
 5. Since this is a data model change, you'll need to implement a migration strategy:
   - For development, you can use a lightweight migration
   - For production, create a mapping model to handle the migration properly
 
 CoreData Relationships:
 ---------------------
 
 - The existing relationships between TimeEntry, ProjectTask, Project, and Proposal are sufficient
 - No new relationships need to be added
 
 Fetched Properties:
 ----------------
 
 Consider adding these fetched properties to the Project entity:
 - productionTimeEntries: All time entries marked as production work
 - supportTimeEntries: All time entries marked as support/overhead work
 
 This will make it easier to generate reports and calculate metrics.
 
 Validation Rules:
 ---------------
 
 - acresCleared should be >= 0
 - dbhPackage (when provided) should be > 0
 - estimatedLabor should be >= 0
 
 Default Values:
 -------------
 
 Implement in awakeFromInsert() methods:
 - Set acresCleared to 0.0 
 - Set estimatedLabor and related costs to 0.0
 - Set defaultLaborRate to 75.0 if not provided
 - Set defaultEquipmentRate to 50.0 if not provided
 */ 