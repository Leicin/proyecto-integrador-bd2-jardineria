

EXEC master.sys.xp_create_subdir N'C:\Backups';
GO

BACKUP DATABASE jardineria TO DISK = 'C:\Backups\jardineria.bak' WITH INIT, COMPRESSION;
BACKUP DATABASE jardineria_staging TO DISK = 'C:\Backups\jardineria_staging.bak' WITH INIT, COMPRESSION;
BACKUP DATABASE jardineria_dm TO DISK = 'C:\Backups\jardineria_dm.bak' WITH INIT, COMPRESSION;
GO