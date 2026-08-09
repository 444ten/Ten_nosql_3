// ============================================================
// ЧАСТИНА 5 — ГРАФОВІ АЛГОРИТМИ (GDS)
// ============================================================

// ------------------------------------------------------------
// 5.1 PageRank на графі фільмів
// ------------------------------------------------------------

// Крок 1: матеріалізуємо ребра фільм-фільм через спільних глядачів
MATCH (m:Movie)<-[r:RATED]-(:User)
WHERE r.rating = 5
WITH m, count(r) AS high
WHERE high >= 20 AND high <= 500
WITH collect(m) AS pool
UNWIND pool AS m1
MATCH (m1)<-[r1:RATED]-(u:User)-[r2:RATED]->(m2:Movie)
WHERE r1.rating = 5 AND r2.rating = 5 AND m1.movieId < m2.movieId AND m2 IN pool
WITH m1, m2, count(u) AS weight
WHERE weight >= 5
WITH m1, m2, weight ORDER BY weight DESC LIMIT 50000
MERGE (m1)-[co:CO_RATED]-(m2)
SET co.weight = weight;

// Крок 2: проєкція
CALL gds.graph.project(
  'movieGraph',
  'Movie',
  { CO_RATED: { orientation: 'UNDIRECTED', properties: 'weight' } }
) YIELD graphName, nodeCount, relationshipCount;

// Крок 3: PageRank
CALL gds.pageRank.stream('movieGraph', {relationshipWeightProperty: 'weight'})
YIELD nodeId, score
WITH gds.util.asNode(nodeId) AS m, score
RETURN m.title AS movie, m.year AS year, round(score, 4) AS pagerank
ORDER BY pagerank DESC
LIMIT 15;

// Крок 4: прибираємо
CALL gds.graph.drop('movieGraph');
MATCH ()-[co:CO_RATED]-() DELETE co;


// ------------------------------------------------------------
// 5.2 Louvain — спільноти користувачів
// ------------------------------------------------------------

// Крок 1: ребра користувач-користувач через спільні улюблені фільми
MATCH (m:Movie)<-[r:RATED]-(:User)
WHERE r.rating = 5
WITH m, count(r) AS high
WHERE high <= 500
WITH collect(m) AS pool
UNWIND pool AS m
MATCH (u1:User)-[r1:RATED]->(m)<-[r2:RATED]-(u2:User)
WHERE r1.rating = 5 AND r2.rating = 5 AND u1.userId < u2.userId
WITH u1, u2, count(m) AS weight
WHERE weight >= 5
WITH u1, u2, weight ORDER BY weight DESC LIMIT 50000
MERGE (u1)-[sim:SIMILAR]-(u2)
SET sim.weight = weight;

// Крок 2: проєкція
CALL gds.graph.project(
  'userSimilarity',
  'User',
  { SIMILAR: { orientation: 'UNDIRECTED', properties: 'weight' } }
) YIELD graphName, nodeCount, relationshipCount;

// Крок 3: Louvain — записуємо communityId у вузли
CALL gds.louvain.write('userSimilarity', {
  writeProperty: 'communityId',
  relationshipWeightProperty: 'weight'
})
YIELD communityCount, modularity, ranLevels
RETURN communityCount, round(modularity, 4) AS modularity, ranLevels;

// Крок 4: 10 найбільших спільнот
MATCH (u:User)
WHERE u.communityId IS NOT NULL
WITH u.communityId AS community, count(*) AS members
ORDER BY members DESC
LIMIT 10
RETURN community, members;

// Крок 5: топ-3 жанри кожної з найбільших спільнот
MATCH (u:User)
WHERE u.communityId IS NOT NULL
WITH u.communityId AS community, count(*) AS members
ORDER BY members DESC LIMIT 5
WITH collect({community: community, members: members}) AS top
UNWIND top AS t
MATCH (u:User {communityId: t.community})-[r:RATED]->(m:Movie)-[:HAS_GENRE]->(g:Genre)
WHERE r.rating >= 4
WITH t.community AS community, t.members AS members, g.name AS genre, count(*) AS cnt
ORDER BY community, cnt DESC
WITH community, members, collect(genre)[0..3] AS top_genres
RETURN community, members, top_genres
ORDER BY members DESC;


// ------------------------------------------------------------
// 5.3 Найкоротший шлях між користувачами (Дейкстра)
// ------------------------------------------------------------

// Крок 1: інвертована вага cost = 1 / weight
MATCH (u1:User)-[s:SIMILAR]-(u2:User)
SET s.cost = 1.0 / s.weight;

// Крок 2: проєкція
CALL gds.graph.project(
  'userGraph',
  'User',
  { SIMILAR: { orientation: 'UNDIRECTED', properties: ['weight', 'cost'] } }
) YIELD graphName, nodeCount, relationshipCount;

// Крок 3: Дейкстра для пари зі зв'язної частини графа
MATCH (source:User {userId: 10}), (target:User {userId: 184})
CALL gds.shortestPath.dijkstra.stream('userGraph', {
  sourceNode: source,
  targetNode: target,
  relationshipWeightProperty: 'cost'
})
YIELD nodeIds, totalCost, costs
RETURN round(totalCost, 4) AS total_cost,
       size(nodeIds) - 1 AS hops,
       [n IN nodeIds | gds.util.asNode(n).userId] AS route;

// Крок 4: прибираємо
CALL gds.graph.drop('userGraph');
MATCH ()-[sim:SIMILAR]-() DELETE sim;
