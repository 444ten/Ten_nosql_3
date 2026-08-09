// ============================================================
// ЧАСТИНА 4 — ВИЯВЛЕННЯ СУПЕРВУЗЛІВ
// ============================================================

// --- 1. Топ-15 вузлів за ступенем (кількістю ребер) ---
MATCH (n)
WITH n, COUNT { (n)--() } AS degree
ORDER BY degree DESC
LIMIT 15
RETURN labels(n)[0] AS label,
       coalesce(n.title, n.name, 'User ' + toString(n.userId)) AS node,
       degree;


// --- 2. Розподіл ступеня за типами вузлів ---
MATCH (n)
WITH labels(n)[0] AS label, COUNT { (n)--() } AS degree
RETURN label,
       count(*)          AS nodes,
       min(degree)       AS min_degree,
       round(avg(degree)) AS avg_degree,
       max(degree)       AS max_degree,
       sum(degree)       AS total_edges
ORDER BY max_degree DESC;


// --- 3. Найпопулярніші фільми (супервузли серед Movie) ---
MATCH (m:Movie)<-[r:RATED]-(:User)
WITH m, count(r) AS ratings
ORDER BY ratings DESC
LIMIT 10
RETURN m.title AS movie, ratings;


// --- 4. Жанри як супервузли ---
MATCH (g:Genre)<-[:HAS_GENRE]-(m:Movie)
WITH g, count(m) AS movies
ORDER BY movies DESC
RETURN g.name AS genre, movies;


// --- 5. Наївний варіант: старт від жанрового супервузла ---
PROFILE
MATCH (g:Genre {name: 'Drama'})<-[:HAS_GENRE]-(m:Movie)<-[r:RATED]-(u:User)
WHERE u.age = 25
RETURN count(DISTINCT m) AS movies;


// --- 6. Той самий результат, але старт із «вузького» боку ---
PROFILE
MATCH (u:User)
WHERE u.age = 25
MATCH (u)-[r:RATED]->(m:Movie)-[:HAS_GENRE]->(g:Genre {name: 'Drama'})
RETURN count(DISTINCT m) AS movies;
