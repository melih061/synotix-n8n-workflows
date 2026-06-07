2-- ============================================================================
-- ENTERPRISE KI-INFRASTRUKTUR - DATABASE SCHEMA
-- ============================================================================
-- SQL Server Schema für Audit Trail, Query History und Archive
-- Getestet mit: Microsoft SQL Server 2019+
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. AUDIT TRAIL (Security & Compliance Logging)
-- ----------------------------------------------------------------------------

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'audit_trail')
BEGIN
    CREATE TABLE audit_trail (
        id INT IDENTITY(1,1) PRIMARY KEY,
        timestamp DATETIME2(3) NOT NULL DEFAULT GETDATE(),
        event_type NVARCHAR(100) NOT NULL,
        user_id NVARCHAR(255) NULL,
        session_id NVARCHAR(255) NULL,
        severity NVARCHAR(20) NOT NULL,
        action NVARCHAR(50) NOT NULL,
        compliance_checks NVARCHAR(MAX) NULL,
        ip_address NVARCHAR(50) NULL,
        user_agent NVARCHAR(500) NULL,

        -- Indexes für Performance
        INDEX idx_timestamp (timestamp DESC),
        INDEX idx_severity (severity),
        INDEX idx_user_id (user_id),
        INDEX idx_event_type (event_type)
    );

    PRINT 'Table audit_trail created successfully';
END
ELSE
BEGIN
    PRINT 'Table audit_trail already exists';
END
GO

-- ----------------------------------------------------------------------------
-- 2. RAG QUERY HISTORY (Knowledge Retrieval Tracking)
-- ----------------------------------------------------------------------------

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'rag_query_history')
BEGIN
    CREATE TABLE rag_query_history (
        id INT IDENTITY(1,1) PRIMARY KEY,
        session_id NVARCHAR(255) NOT NULL,
        query NVARCHAR(MAX) NOT NULL,
        answer NVARCHAR(MAX) NULL,
        sources NVARCHAR(MAX) NULL,
        mode NVARCHAR(50) NOT NULL DEFAULT 'knowledge_base',
        num_sources INT NOT NULL DEFAULT 0,
        timestamp DATETIME2(3) NOT NULL DEFAULT GETDATE(),
        user_id NVARCHAR(255) NULL,

        -- Indexes
        INDEX idx_session_id (session_id),
        INDEX idx_timestamp (timestamp DESC),
        INDEX idx_mode (mode),
        INDEX idx_user_id (user_id)
    );

    PRINT 'Table rag_query_history created successfully';
END
ELSE
BEGIN
    PRINT 'Table rag_query_history already exists';
END
GO

-- ----------------------------------------------------------------------------
-- 3. KNOWLEDGE ARCHIVE (Long-term Storage)
-- ----------------------------------------------------------------------------

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'knowledge_archive')
BEGIN
    CREATE TABLE knowledge_archive (
        id INT IDENTITY(1,1) PRIMARY KEY,
        session_id NVARCHAR(255) NOT NULL,
        timestamp DATETIME2(3) NOT NULL DEFAULT GETDATE(),
        route_category NVARCHAR(100) NOT NULL,
        result_data NVARCHAR(MAX) NULL,
        user_id NVARCHAR(255) NULL,

        -- Indexes
        INDEX idx_timestamp (timestamp DESC),
        INDEX idx_route_category (route_category),
        INDEX idx_session_id (session_id),
        INDEX idx_user_id (user_id)
    );

    PRINT 'Table knowledge_archive created successfully';
END
ELSE
BEGIN
    PRINT 'Table knowledge_archive already exists';
END
GO

-- ----------------------------------------------------------------------------
-- 4. SYSTEM METRICS (Performance & Monitoring)
-- ----------------------------------------------------------------------------

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'system_metrics')
BEGIN
    CREATE TABLE system_metrics (
        id INT IDENTITY(1,1) PRIMARY KEY,
        timestamp DATETIME2(3) NOT NULL DEFAULT GETDATE(),
        metric_name NVARCHAR(100) NOT NULL,
        metric_value FLOAT NOT NULL,
        metric_unit NVARCHAR(50) NULL,
        workflow_id NVARCHAR(100) NULL,
        metadata NVARCHAR(MAX) NULL,

        -- Indexes
        INDEX idx_timestamp (timestamp DESC),
        INDEX idx_metric_name (metric_name),
        INDEX idx_workflow_id (workflow_id)
    );

    PRINT 'Table system_metrics created successfully';
END
ELSE
BEGIN
    PRINT 'Table system_metrics already exists';
END
GO

-- ----------------------------------------------------------------------------
-- 5. USER ACTIVITY (Analytics & Reporting)
-- ----------------------------------------------------------------------------

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'user_activity')
BEGIN
    CREATE TABLE user_activity (
        id INT IDENTITY(1,1) PRIMARY KEY,
        user_id NVARCHAR(255) NOT NULL,
        session_id NVARCHAR(255) NOT NULL,
        activity_type NVARCHAR(100) NOT NULL,
        timestamp DATETIME2(3) NOT NULL DEFAULT GETDATE(),
        department NVARCHAR(100) NULL,
        device_info NVARCHAR(500) NULL,

        -- Indexes
        INDEX idx_user_id (user_id),
        INDEX idx_timestamp (timestamp DESC),
        INDEX idx_activity_type (activity_type),
        INDEX idx_department (department)
    );

    PRINT 'Table user_activity created successfully';
END
ELSE
BEGIN
    PRINT 'Table user_activity already exists';
END
GO

-- ----------------------------------------------------------------------------
-- 6. STORED PROCEDURES
-- ----------------------------------------------------------------------------

-- Procedure: Cleanup alte Audit Logs
IF EXISTS (SELECT * FROM sys.procedures WHERE name = 'sp_cleanup_audit_trail')
    DROP PROCEDURE sp_cleanup_audit_trail;
GO

CREATE PROCEDURE sp_cleanup_audit_trail
    @retention_days INT = 365
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @cutoff_date DATETIME2 = DATEADD(day, -@retention_days, GETDATE());
    DECLARE @deleted_count INT;

    BEGIN TRANSACTION;

    DELETE FROM audit_trail
    WHERE timestamp < @cutoff_date
      AND severity NOT IN ('CRITICAL', 'HIGH'); -- Behalte wichtige Events

    SET @deleted_count = @@ROWCOUNT;

    COMMIT TRANSACTION;

    PRINT 'Deleted ' + CAST(@deleted_count AS NVARCHAR(10)) + ' old audit trail records';

    RETURN @deleted_count;
END
GO

-- Procedure: Täglicher Compliance Report
IF EXISTS (SELECT * FROM sys.procedures WHERE name = 'sp_daily_compliance_report')
    DROP PROCEDURE sp_daily_compliance_report;
GO

CREATE PROCEDURE sp_daily_compliance_report
    @report_date DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @report_date IS NULL
        SET @report_date = CAST(GETDATE() AS DATE);

    -- Summary
    SELECT
        CAST(@report_date AS DATE) as report_date,
        COUNT(*) as total_events,
        COUNT(DISTINCT user_id) as unique_users,
        COUNT(DISTINCT session_id) as unique_sessions,
        SUM(CASE WHEN severity = 'CRITICAL' THEN 1 ELSE 0 END) as critical_events,
        SUM(CASE WHEN severity = 'HIGH' THEN 1 ELSE 0 END) as high_events,
        SUM(CASE WHEN severity = 'MEDIUM' THEN 1 ELSE 0 END) as medium_events,
        SUM(CASE WHEN severity = 'LOW' THEN 1 ELSE 0 END) as low_events,
        SUM(CASE WHEN action = 'BLOCKED' THEN 1 ELSE 0 END) as blocked_events
    FROM audit_trail
    WHERE CAST(timestamp AS DATE) = @report_date;

    -- Details by Event Type
    SELECT
        event_type,
        severity,
        COUNT(*) as count,
        COUNT(DISTINCT user_id) as unique_users
    FROM audit_trail
    WHERE CAST(timestamp AS DATE) = @report_date
    GROUP BY event_type, severity
    ORDER BY severity DESC, count DESC;

    -- Top Users
    SELECT TOP 10
        user_id,
        COUNT(*) as event_count,
        MAX(severity) as max_severity
    FROM audit_trail
    WHERE CAST(timestamp AS DATE) = @report_date
    GROUP BY user_id
    ORDER BY event_count DESC;
END
GO

-- Procedure: Query Performance Analytics
IF EXISTS (SELECT * FROM sys.procedures WHERE name = 'sp_query_performance_analytics')
    DROP PROCEDURE sp_query_performance_analytics;
GO

CREATE PROCEDURE sp_query_performance_analytics
    @hours_back INT = 24
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @start_time DATETIME2 = DATEADD(hour, -@hours_back, GETDATE());

    -- Average response time by mode
    SELECT
        mode,
        COUNT(*) as query_count,
        AVG(num_sources) as avg_sources_used,
        COUNT(DISTINCT user_id) as unique_users,
        COUNT(DISTINCT session_id) as unique_sessions
    FROM rag_query_history
    WHERE timestamp >= @start_time
    GROUP BY mode
    ORDER BY query_count DESC;

    -- Popular queries (ähnliche Queries gruppiert)
    SELECT TOP 20
        LEFT(query, 100) as query_preview,
        COUNT(*) as frequency,
        AVG(num_sources) as avg_sources
    FROM rag_query_history
    WHERE timestamp >= @start_time
    GROUP BY LEFT(query, 100)
    ORDER BY frequency DESC;
END
GO

-- Procedure: User Activity Summary
IF EXISTS (SELECT * FROM sys.procedures WHERE name = 'sp_user_activity_summary')
    DROP PROCEDURE sp_user_activity_summary;
GO

CREATE PROCEDURE sp_user_activity_summary
    @user_id NVARCHAR(255) = NULL,
    @days_back INT = 7
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @start_time DATETIME2 = DATEADD(day, -@days_back, GETDATE());

    IF @user_id IS NULL
    BEGIN
        -- All users summary
        SELECT
            user_id,
            COUNT(*) as total_activities,
            COUNT(DISTINCT session_id) as unique_sessions,
            COUNT(DISTINCT activity_type) as activity_types,
            MIN(timestamp) as first_activity,
            MAX(timestamp) as last_activity
        FROM user_activity
        WHERE timestamp >= @start_time
        GROUP BY user_id
        ORDER BY total_activities DESC;
    END
    ELSE
    BEGIN
        -- Specific user detail
        SELECT
            activity_type,
            COUNT(*) as count,
            MIN(timestamp) as first_occurrence,
            MAX(timestamp) as last_occurrence
        FROM user_activity
        WHERE user_id = @user_id
          AND timestamp >= @start_time
        GROUP BY activity_type
        ORDER BY count DESC;
    END
END
GO

-- ----------------------------------------------------------------------------
-- 7. VIEWS
-- ----------------------------------------------------------------------------

-- View: Recent Critical Events
IF EXISTS (SELECT * FROM sys.views WHERE name = 'v_recent_critical_events')
    DROP VIEW v_recent_critical_events;
GO

CREATE VIEW v_recent_critical_events AS
SELECT
    timestamp,
    event_type,
    user_id,
    severity,
    action,
    compliance_checks,
    ip_address
FROM audit_trail
WHERE severity IN ('CRITICAL', 'HIGH')
  AND timestamp >= DATEADD(day, -7, GETDATE());
GO

-- View: Query Analytics Dashboard
IF EXISTS (SELECT * FROM sys.views WHERE name = 'v_query_analytics_dashboard')
    DROP VIEW v_query_analytics_dashboard;
GO

CREATE VIEW v_query_analytics_dashboard AS
SELECT
    CAST(timestamp AS DATE) as query_date,
    mode,
    COUNT(*) as query_count,
    AVG(num_sources) as avg_sources,
    COUNT(DISTINCT user_id) as unique_users
FROM rag_query_history
WHERE timestamp >= DATEADD(day, -30, GETDATE())
GROUP BY CAST(timestamp AS DATE), mode;
GO

-- ----------------------------------------------------------------------------
-- 8. INITIAL DATA & TESTING
-- ----------------------------------------------------------------------------

-- Test Insert: Audit Trail
INSERT INTO audit_trail (event_type, user_id, session_id, severity, action, compliance_checks)
VALUES
    ('system_test', 'admin', 'test-session-001', 'LOW', 'ALLOWED', '{"test": true}');

PRINT 'Test record inserted into audit_trail';

-- Test Insert: RAG Query History
INSERT INTO rag_query_history (session_id, query, answer, mode, num_sources, user_id)
VALUES
    ('test-session-001', 'Test query', 'Test answer', 'knowledge_base', 3, 'admin');

PRINT 'Test record inserted into rag_query_history';

-- ----------------------------------------------------------------------------
-- 9. MAINTENANCE JOBS (Optional - SQL Server Agent)
-- ----------------------------------------------------------------------------

-- Beispiel Cleanup Job (manuell in SQL Server Agent erstellen)
/*
USE msdb;
GO

EXEC sp_add_job
    @job_name = N'KI_Infrastructure_Cleanup',
    @enabled = 1,
    @description = N'Cleanup old audit trail records';

EXEC sp_add_jobstep
    @job_name = N'KI_Infrastructure_Cleanup',
    @step_name = N'Run Cleanup Procedure',
    @subsystem = N'TSQL',
    @command = N'EXEC sp_cleanup_audit_trail @retention_days = 365',
    @database_name = N'EnterpriseDB';

EXEC sp_add_schedule
    @schedule_name = N'Daily_3AM',
    @freq_type = 4, -- Daily
    @freq_interval = 1,
    @active_start_time = 030000; -- 03:00:00

EXEC sp_attach_schedule
    @job_name = N'KI_Infrastructure_Cleanup',
    @schedule_name = N'Daily_3AM';
GO
*/

-- ----------------------------------------------------------------------------
-- 10. VERIFICATION
-- ----------------------------------------------------------------------------

PRINT '============================================================================';
PRINT 'Database Schema Setup Complete';
PRINT '============================================================================';
PRINT '';
PRINT 'Tables created:';
PRINT '  - audit_trail';
PRINT '  - rag_query_history';
PRINT '  - knowledge_archive';
PRINT '  - system_metrics';
PRINT '  - user_activity';
PRINT '';
PRINT 'Stored Procedures created:';
PRINT '  - sp_cleanup_audit_trail';
PRINT '  - sp_daily_compliance_report';
PRINT '  - sp_query_performance_analytics';
PRINT '  - sp_user_activity_summary';
PRINT '';
PRINT 'Views created:';
PRINT '  - v_recent_critical_events';
PRINT '  - v_query_analytics_dashboard';
PRINT '';
PRINT 'Test the setup with:';
PRINT '  EXEC sp_daily_compliance_report;';
PRINT '  EXEC sp_query_performance_analytics;';
PRINT '  SELECT * FROM v_recent_critical_events;';
PRINT '============================================================================';
