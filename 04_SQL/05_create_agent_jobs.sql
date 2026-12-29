/* ============================================================================
   05_create_agent_jobs.sql
   AdventureWorks2019 SSIS Data Warehouse - SQL Agent orchestration

   Prerequisites:
     1. SSIS_DB DDL scripts 01-04 executed.
     2. PRODPROJ_SSIS_DB deployed to SSISDB:
        /SSISDB/BI33/PRODPROJ_SSIS_DB (17 packages).
     3. SQL Server Agent service is running.
     4. Run as a login with sysadmin (or SQLAgentOperatorRole + ownership rights).
     5. CSV files placed in 02_CSV_Input (Mashbir.csv, Mega.csv, Retailers.csv)
        and that folder grants Modify to the SQL Agent service account, because
        mrrRetailFiles moves each processed file to 02_CSV_Input\Archive.

   Design:
     Only MrrLoadingJob has a schedule (Sunday 04:00). The remaining 7 jobs are
     chained with sp_start_job in the last step of the preceding job, so exactly
     one ETL chain runs at a time with no overlapping packages.

   Re-runnable: existing copies of the 8 jobs below are dropped first.
   ============================================================================ */

USE msdb;
GO

SET NOCOUNT ON;
GO

/* ---------- Configurable environment values (single place to edit) --------- */
CREATE TABLE #Config
(
    ServerName    NVARCHAR(128) NOT NULL,
    CatalogFolder NVARCHAR(128) NOT NULL,
    ProjectName   NVARCHAR(128) NOT NULL
);
INSERT #Config (ServerName, CatalogFolder, ProjectName)
VALUES (N'.\DEV2025', N'BI33', N'PRODPROJ_SSIS_DB');
GO

/* ---------- Helper: create one SSIS job step -------------------------------
   sp_add_jobstep @command does not accept '+' string expressions directly,
   so the command is built in a local variable first. Backslashes and quotes
   match the exact dtexec syntax used by the SSIS Catalog job step UI.
   -------------------------------------------------------------------------- */
CREATE PROCEDURE #AddSsisStep
    @JobName     SYSNAME,
    @StepName    SYSNAME,
    @StepId      INT,
    @PackageName SYSNAME,
    @LastStep    BIT = 0
AS
BEGIN
    DECLARE @ServerName    NVARCHAR(128);
    DECLARE @CatalogFolder NVARCHAR(128);
    DECLARE @ProjectName   NVARCHAR(128);
    DECLARE @cmd NVARCHAR(4000);

    SELECT @ServerName = ServerName,
           @CatalogFolder = CatalogFolder,
           @ProjectName = ProjectName
    FROM #Config;

    SET @cmd = N'/ISSERVER "\"\SSISDB\' + @CatalogFolder + N'\' + @ProjectName
             + N'\' + @PackageName + N'.dtsx\""'
             + N' /SERVER "\"' + @ServerName + N'\""'
             + N' /Par "\"$ServerOption::LOGGING_LEVEL(Int16)\"";1'
             + N' /Par "\"$ServerOption::SYNCHRONIZED(Boolean)\"";True'
             + N' /CALLERINFO SQLAGENT /REPORTING E';

    DECLARE @SuccessAction INT = CASE WHEN @LastStep = 1 THEN 1 ELSE 3 END; -- 3=next step, 1=quit success

    EXEC msdb.dbo.sp_add_jobstep
        @job_name          = @JobName,
        @step_id           = @StepId,
        @step_name         = @StepName,
        @subsystem         = N'SSIS',
        @command           = @cmd,
        @on_success_action = @SuccessAction,
        @on_fail_action    = 2,                                            -- 2=quit with failure
        @retry_attempts    = 0,
        @retry_interval    = 0;
END;
GO

/* ---------- Helper: create the TSQL sp_start_job chaining step ------------- */
CREATE PROCEDURE #AddChainStep
    @JobName     SYSNAME,
    @StepName    SYSNAME,
    @StepId      INT,
    @NextJobName SYSNAME
AS
BEGIN
    DECLARE @cmd NVARCHAR(4000) = N'EXEC msdb.dbo.sp_start_job N'''
                                + REPLACE(@NextJobName, N'''', N'''''') + N''';';

    EXEC msdb.dbo.sp_add_jobstep
        @job_name          = @JobName,
        @step_id           = @StepId,
        @step_name         = @StepName,
        @subsystem         = N'TSQL',
        @command           = @cmd,
        @on_success_action = 1,   -- quit with success
        @on_fail_action    = 2,   -- quit with failure
        @retry_attempts    = 0,
        @retry_interval    = 0;
END;
GO

/* ---------- Remove existing copies of the 8 project jobs ------------------- */
IF EXISTS (SELECT 1 FROM msdb.dbo.sysjobs WHERE name = N'MrrLoadingJob')
    EXEC msdb.dbo.sp_delete_job @job_name = N'MrrLoadingJob', @delete_unused_schedule = 1;
IF EXISTS (SELECT 1 FROM msdb.dbo.sysjobs WHERE name = N'Cus_Stg2DimJob')
    EXEC msdb.dbo.sp_delete_job @job_name = N'Cus_Stg2DimJob', @delete_unused_schedule = 1;
IF EXISTS (SELECT 1 FROM msdb.dbo.sysjobs WHERE name = N'Emp_Stg2DimJob')
    EXEC msdb.dbo.sp_delete_job @job_name = N'Emp_Stg2DimJob', @delete_unused_schedule = 1;
IF EXISTS (SELECT 1 FROM msdb.dbo.sysjobs WHERE name = N'Prd_Stg2DimJob')
    EXEC msdb.dbo.sp_delete_job @job_name = N'Prd_Stg2DimJob', @delete_unused_schedule = 1;
IF EXISTS (SELECT 1 FROM msdb.dbo.sysjobs WHERE name = N'Rtl_Stg2DimJob')
    EXEC msdb.dbo.sp_delete_job @job_name = N'Rtl_Stg2DimJob', @delete_unused_schedule = 1;
IF EXISTS (SELECT 1 FROM msdb.dbo.sysjobs WHERE name = N'Str_Stg2DimJob')
    EXEC msdb.dbo.sp_delete_job @job_name = N'Str_Stg2DimJob', @delete_unused_schedule = 1;
IF EXISTS (SELECT 1 FROM msdb.dbo.sysjobs WHERE name = N'FactOrders_Stg2DWHJob')
    EXEC msdb.dbo.sp_delete_job @job_name = N'FactOrders_Stg2DWHJob', @delete_unused_schedule = 1;
IF EXISTS (SELECT 1 FROM msdb.dbo.sysjobs WHERE name = N'FactRetailOrders_Stg2DWHJob')
    EXEC msdb.dbo.sp_delete_job @job_name = N'FactRetailOrders_Stg2DWHJob', @delete_unused_schedule = 1;
GO

/* ---------- 1. MrrLoadingJob (scheduled entry point) ----------------------- */
EXEC msdb.dbo.sp_add_job
    @job_name         = N'MrrLoadingJob',
    @enabled          = 1,
    @description      = N'Step 1: load mrr landing layer, then start Cus_Stg2DimJob';
EXEC #AddSsisStep N'MrrLoadingJob', N'mrrOrders',      1, N'mrrOrders';
EXEC #AddSsisStep N'MrrLoadingJob', N'mrrDimTables',   2, N'mrrDimTables';
EXEC #AddSsisStep N'MrrLoadingJob', N'mrrRetailFiles', 3, N'mrrRetailFiles';
EXEC #AddChainStep N'MrrLoadingJob', N'Start Cus_Stg2DimJob', 4, N'Cus_Stg2DimJob';
EXEC msdb.dbo.sp_add_jobserver @job_name = N'MrrLoadingJob', @server_name = N'(local)';
GO

/* ---------- 2. Cus_Stg2DimJob ---------------------------------------------- */
EXEC msdb.dbo.sp_add_job
    @job_name         = N'Cus_Stg2DimJob',
    @enabled          = 1,
    @description      = N'Step 2: staging and dimension load for Customers';
EXEC #AddSsisStep N'Cus_Stg2DimJob', N'stgCustomers',  1, N'stgCustomers';
EXEC #AddSsisStep N'Cus_Stg2DimJob', N'DimCustomers',  2, N'DimCustomers';
EXEC #AddChainStep N'Cus_Stg2DimJob', N'Start Emp_Stg2DimJob', 3, N'Emp_Stg2DimJob';
EXEC msdb.dbo.sp_add_jobserver @job_name = N'Cus_Stg2DimJob', @server_name = N'(local)';
GO

/* ---------- 3. Emp_Stg2DimJob ---------------------------------------------- */
EXEC msdb.dbo.sp_add_job
    @job_name         = N'Emp_Stg2DimJob',
    @enabled          = 1,
    @description      = N'Step 3: staging and dimension load for Employees';
EXEC #AddSsisStep N'Emp_Stg2DimJob', N'stgEmployees',  1, N'stgEmployees';
EXEC #AddSsisStep N'Emp_Stg2DimJob', N'DimEmployees',  2, N'DimEmployees';
EXEC #AddChainStep N'Emp_Stg2DimJob', N'Start Prd_Stg2DimJob', 3, N'Prd_Stg2DimJob';
EXEC msdb.dbo.sp_add_jobserver @job_name = N'Emp_Stg2DimJob', @server_name = N'(local)';
GO

/* ---------- 4. Prd_Stg2DimJob ---------------------------------------------- */
EXEC msdb.dbo.sp_add_job
    @job_name         = N'Prd_Stg2DimJob',
    @enabled          = 1,
    @description      = N'Step 4: staging and SCD Type 2 load for Products';
EXEC #AddSsisStep N'Prd_Stg2DimJob', N'stgProducts',   1, N'stgProducts';
EXEC #AddSsisStep N'Prd_Stg2DimJob', N'DimProducts',   2, N'DimProducts';
EXEC #AddChainStep N'Prd_Stg2DimJob', N'Start Rtl_Stg2DimJob', 3, N'Rtl_Stg2DimJob';
EXEC msdb.dbo.sp_add_jobserver @job_name = N'Prd_Stg2DimJob', @server_name = N'(local)';
GO

/* ---------- 5. Rtl_Stg2DimJob ---------------------------------------------- */
EXEC msdb.dbo.sp_add_job
    @job_name         = N'Rtl_Stg2DimJob',
    @enabled          = 1,
    @description      = N'Step 5: staging and dimension load for Retailers';
EXEC #AddSsisStep N'Rtl_Stg2DimJob', N'stgRetailers',  1, N'stgRetailers';
EXEC #AddSsisStep N'Rtl_Stg2DimJob', N'DimRetailers',  2, N'DimRetailers';
EXEC #AddChainStep N'Rtl_Stg2DimJob', N'Start Str_Stg2DimJob', 3, N'Str_Stg2DimJob';
EXEC msdb.dbo.sp_add_jobserver @job_name = N'Rtl_Stg2DimJob', @server_name = N'(local)';
GO

/* ---------- 6. Str_Stg2DimJob ---------------------------------------------- */
EXEC msdb.dbo.sp_add_job
    @job_name         = N'Str_Stg2DimJob',
    @enabled          = 1,
    @description      = N'Step 6: staging and dimension load for Stores';
EXEC #AddSsisStep N'Str_Stg2DimJob', N'stgStores',     1, N'stgStores';
EXEC #AddSsisStep N'Str_Stg2DimJob', N'DimStores',     2, N'DimStores';
EXEC #AddChainStep N'Str_Stg2DimJob', N'Start FactOrders_Stg2DWHJob', 3, N'FactOrders_Stg2DWHJob';
EXEC msdb.dbo.sp_add_jobserver @job_name = N'Str_Stg2DimJob', @server_name = N'(local)';
GO

/* ---------- 7. FactOrders_Stg2DWHJob --------------------------------------- */
EXEC msdb.dbo.sp_add_job
    @job_name         = N'FactOrders_Stg2DWHJob',
    @enabled          = 1,
    @description      = N'Step 7: staging and append-only load for FactOrders';
EXEC #AddSsisStep N'FactOrders_Stg2DWHJob', N'stgOrders',    1, N'stgOrders';
EXEC #AddSsisStep N'FactOrders_Stg2DWHJob', N'FactOrders',   2, N'FactOrders';
EXEC #AddChainStep N'FactOrders_Stg2DWHJob', N'Start FactRetailOrders_Stg2DWHJob', 3, N'FactRetailOrders_Stg2DWHJob';
EXEC msdb.dbo.sp_add_jobserver @job_name = N'FactOrders_Stg2DWHJob', @server_name = N'(local)';
GO

/* ---------- 8. FactRetailOrders_Stg2DWHJob --------------------------------- */
EXEC msdb.dbo.sp_add_job
    @job_name         = N'FactRetailOrders_Stg2DWHJob',
    @enabled          = 1,
    @description      = N'Step 8: staging and append-only load for FactRetailOrders';
EXEC #AddSsisStep N'FactRetailOrders_Stg2DWHJob', N'stgRetailOrders',   1, N'stgRetailOrders';
EXEC #AddSsisStep N'FactRetailOrders_Stg2DWHJob', N'FactRetailOrders',  2, N'FactRetailOrders', @LastStep = 1;
EXEC msdb.dbo.sp_add_jobserver @job_name = N'FactRetailOrders_Stg2DWHJob', @server_name = N'(local)';
GO

/* ---------- Weekly schedule on the entry job only --------------------------
   freq_type    = 8  -> weekly
   freq_interval= 1  -> Sunday
   active_start_time = 160000 -> 04:00:00
   -------------------------------------------------------------------------- */
EXEC msdb.dbo.sp_add_jobschedule
    @job_name          = N'MrrLoadingJob',
    @name              = N'Weekly_Sunday_0400',
    @enabled           = 1,
    @freq_type         = 8,
    @freq_interval     = 1,
    @freq_recurrence_factor = 1,
    @active_start_time = 160000;
GO

/* ---------- Verification -------------------------------------------------- */
SELECT j.name AS JobName,
       COUNT(s.step_id) AS StepCount,
       MAX(CASE WHEN s.step_id = 1 THEN s.command END) AS FirstStepCommand
FROM msdb.dbo.sysjobs j
JOIN msdb.dbo.sysjobsteps s ON s.job_id = j.job_id
WHERE j.name IN (N'MrrLoadingJob', N'Cus_Stg2DimJob', N'Emp_Stg2DimJob',
                 N'Prd_Stg2DimJob', N'Rtl_Stg2DimJob', N'Str_Stg2DimJob',
                 N'FactOrders_Stg2DWHJob', N'FactRetailOrders_Stg2DWHJob')
GROUP BY j.name
ORDER BY j.name;
GO
