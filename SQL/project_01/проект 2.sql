SELECT key_skills_1, count(*) AS num_mention
FROM public.parcing_table
GROUP BY key_skills_1 
ORDER BY num_mention DESC;