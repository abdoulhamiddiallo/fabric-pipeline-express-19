-- WH_Paris : vérification après l'exécution complète
SELECT 'eba_stress' AS source, COUNT(*) AS lignes FROM LH_Paris.dbo.eba_stress
UNION ALL SELECT 'ecb_stress', COUNT(*) FROM LH_Paris.dbo.ecb_stress
UNION ALL SELECT 'stress_rank', COUNT(*) FROM dbo.stress_rank;

SELECT TOP 10 rk, bank, country, loss_bp, loss_fl_bp
FROM dbo.stress_rank ORDER BY rk;

SELECT country, COUNT(*) AS banques, CAST(AVG(loss_bp) AS DECIMAL(9,1)) AS perte_moyenne_pb
FROM dbo.stress_rank GROUP BY country ORDER BY perte_moyenne_pb DESC;

SELECT banks, avg_loss_bp, over_500, worst_bank, worst_bp, worst_country, country_avg_bp, ecb_banks, ecb_over_900, msg
FROM dbo.stress_verdict;
