-- WH_Paris : la procédure appelée par l'activité Stored procedure « Rank banks »
CREATE OR ALTER PROCEDURE dbo.usp_stress_rank @top INT = 5
AS
BEGIN
    -- 1. Les 64 banques de l'EBA, nettoyées et classées
    DROP TABLE IF EXISTS dbo.stress_rank;
    CREATE TABLE dbo.stress_rank AS
    SELECT CAST(LEFT(Prop_0, 2) AS VARCHAR(2)) AS country,
           CAST(REPLACE(REPLACE(SUBSTRING(Prop_0, 6, 200), NCHAR(8212), '-'), NCHAR(8211), '-') AS VARCHAR(200)) AS bank,
           CAST(-TRY_CAST(Prop_2 AS DECIMAL(9,2)) AS DECIMAL(9,2)) AS loss_bp,
           CAST(-TRY_CAST(Prop_1 AS DECIMAL(9,2)) AS DECIMAL(9,2)) AS loss_fl_bp,
           CAST(RANK() OVER (ORDER BY TRY_CAST(Prop_2 AS DECIMAL(9,2))) AS INT) AS rk
    FROM LH_Paris.dbo.eba_stress
    WHERE TRY_CAST(Prop_2 AS DECIMAL(9,2)) IS NOT NULL;

    -- 2. Les chiffres du verdict
    DECLARE @n INT, @avg INT, @n500 INT, @wb VARCHAR(200), @wc VARCHAR(2), @wbp INT,
            @cc VARCHAR(2), @cavg INT, @cn INT, @mn INT, @m900 INT, @mbig VARCHAR(200), @rows VARCHAR(4000);
    SELECT @n = COUNT(*), @avg = CAST(ROUND(AVG(loss_bp), 0) AS INT),
           @n500 = SUM(CASE WHEN loss_bp >= 500 THEN 1 ELSE 0 END)
    FROM dbo.stress_rank;
    SELECT TOP 1 @wb = bank, @wc = country, @wbp = CAST(ROUND(loss_bp, 0) AS INT) FROM dbo.stress_rank ORDER BY rk;
    SELECT TOP 1 @cc = country, @cavg = CAST(ROUND(AVG(loss_bp), 0) AS INT), @cn = COUNT(*)
    FROM dbo.stress_rank GROUP BY country HAVING COUNT(*) >= 2 ORDER BY AVG(loss_bp) DESC;
    SELECT @mn = COUNT(*), @m900 = SUM(CASE WHEN Prop_5 LIKE '>%' THEN 1 ELSE 0 END)
    FROM LH_Paris.dbo.ecb_stress WHERE Prop_1 = 'SSM';
    SELECT TOP 1 @mbig = CAST(REPLACE(Prop_0, NCHAR(8203), '') AS VARCHAR(200))
    FROM LH_Paris.dbo.ecb_stress WHERE Prop_1 = 'SSM' AND Prop_5 LIKE '>%' ORDER BY TRY_CAST(Prop_11 AS FLOAT) DESC;
    SELECT @rows = STRING_AGG(CAST(CONCAT('<tr><td>', rk, '</td><td>', bank, '</td><td>', country,
           '</td><td style="text-align:right"><b>', CAST(ROUND(loss_bp, 0) AS INT), ' pb</b></td></tr>') AS VARCHAR(4000)), '')
           WITHIN GROUP (ORDER BY rk)
    FROM dbo.stress_rank WHERE rk <= @top;

    -- 3. Une ligne : l'objet, le courriel HTML et le résumé
    DROP TABLE IF EXISTS dbo.stress_verdict;
    CREATE TABLE dbo.stress_verdict AS
    SELECT @n AS banks, @avg AS avg_loss_bp, @n500 AS over_500, @wb AS worst_bank, @wbp AS worst_bp,
           @cc AS worst_country, @cavg AS country_avg_bp, @mn AS ecb_banks, @m900 AS ecb_over_900,
           CAST(CONCAT('Stress test : ', @wb, ' perdrait ', @wbp, ' pb de CET1') AS VARCHAR(300)) AS subject,
           CAST(CONCAT('<h2 style="color:#0b2545">Paris, salle de crise</h2>',
                '<p>Scénario adverse 2025-2027, <b>', @n, '</b> grandes banques européennes : perte moyenne de <b>',
                @avg, ' pb</b> de ratio CET1, <b>', @n500, '</b> au-delà de 500 pb.</p>',
                '<table border="1" cellpadding="6" style="border-collapse:collapse">',
                '<tr><th>Rang</th><th>Banque</th><th>Pays</th><th>Perte</th></tr>',
                @rows, '</table>',
                '<p>Pays le plus exposé : <b>', @cc, '</b>, ', @cavg, ' pb en moyenne sur ', @cn, ' banques.</p>',
                '<p>BCE, ', @mn, ' banques moyennes : <b>', @m900, '</b> au-delà de 900 pb, dont ', @mbig, '.</p>',
                '<p style="color:#7a8ca0;font-size:11px">Sources : EBA et BCE, stress test 2025.</p>') AS VARCHAR(8000)) AS html,
           CAST(CONCAT(@n, ' banques, perte moyenne ', @avg, ' pb, ', @n500, ' au-delà de 500 pb. La plus touchée : ',
                @wb, ' (', @wc, '), ', @wbp, ' pb. Pays le plus exposé : ', @cc, ', ', @cavg, ' pb sur ', @cn,
                ' banques. BCE : ', @m900, ' banques moyennes sur ', @mn, ' au-delà de 900 pb, dont ', @mbig, '.') AS VARCHAR(1000)) AS msg;
END;
