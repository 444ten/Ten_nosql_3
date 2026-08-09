// ============================================================
// ЧАСТИНА 3 — ЗАПИТИ РІЗНОЇ СКЛАДНОСТІ
// ============================================================

// --- Запит 1. Фільми жанру Thriller із середнім рейтингом > 4.0 ---
MATCH (m:Movie)-[:HAS_GENRE]->(:Genre {name: 'Thriller'})
MATCH (m)<-[r:RATED]-(:User)
WITH m, avg(r.rating) AS avg_rating, count(r) AS votes
WHERE avg_rating > 4.0
RETURN m.title AS movie, round(avg_rating, 2) AS avg_rating, votes
ORDER BY avg_rating DESC
LIMIT 10;


// --- Запит 2. Користувачі, які поставили 5 більш ніж 50 фільмам ---
MATCH (u:User)-[r:RATED]->(:Movie)
WHERE r.rating = 5
WITH u, count(r) AS fives
WHERE fives > 50
RETURN u.userId AS user, u.gender AS gender, u.age AS age, fives
ORDER BY fives DESC
LIMIT 10;


// --- Запит 2а. Перевірка: чи справді чоловіки щедріші на п'ятірки ---
MATCH (u:User)
WITH u.gender AS g, count(*) AS total
WITH collect({g: g, total: total}) AS base
MATCH (u:User)-[r:RATED]->(:Movie) WHERE r.rating = 5
WITH base, u, count(r) AS fives
WHERE fives > 50
WITH base, u.gender AS g, count(*) AS heavy
UNWIND base AS b
WITH g, heavy, b WHERE b.g = g
RETURN g AS gender, b.total AS users_total, heavy AS heavy_raters,
       round(100.0 * heavy / b.total, 1) AS pct_of_gender;


// --- Запит 3. Фільми, які обидва користувачі (1 і 2) оцінили на 4+ ---
MATCH (u1:User {userId: 1})-[r1:RATED]->(m:Movie)<-[r2:RATED]-(u2:User {userId: 2})
WHERE r1.rating >= 4 AND r2.rating >= 4
RETURN m.title AS movie, r1.rating AS rating_user1, r2.rating AS rating_user2
ORDER BY movie;


// --- Запит 4. Жанри: середній рейтинг і кількість оцінок ---
MATCH (g:Genre)<-[:HAS_GENRE]-(m:Movie)<-[r:RATED]-(:User)
WITH g, avg(r.rating) AS avg_rating, count(r) AS ratings_count,
     count(DISTINCT m) AS movies_count
RETURN g.name AS genre,
       round(avg_rating, 3) AS avg_rating,
       ratings_count,
       movies_count
ORDER BY avg_rating DESC;


// --- Запит 5. Рекомендація "схожі користувачі також дивилися" ---
// Крок 1: знаходимо користувачів зі схожими смаками (спільні високі оцінки)
// Крок 2: беремо фільми, які вони оцінили високо, а цільовий користувач не бачив
MATCH (target:User {userId: 1})-[r1:RATED]->(m:Movie)<-[r2:RATED]-(peer:User)
WHERE r1.rating >= 4 AND r2.rating >= 4 AND target <> peer
WITH target, peer, count(m) AS common_movies
WHERE common_movies >= 5
WITH target, peer, common_movies
ORDER BY common_movies DESC
LIMIT 50
MATCH (peer)-[r:RATED]->(rec:Movie)
WHERE r.rating >= 4 AND NOT (target)-[:RATED]->(rec)
WITH rec, count(DISTINCT peer) AS recommended_by, avg(r.rating) AS avg_rating
RETURN rec.title AS movie,
       recommended_by,
       round(avg_rating, 2) AS avg_rating
ORDER BY recommended_by DESC, avg_rating DESC
LIMIT 10;


// --- Запит 5а. Оцінка якості рекомендацій: часовий holdout ---
// Ранні 80% високих оцінок = навчальна частина, пізні 20% = приховані.
// Замініть 10 на потрібний userId.
MATCH (u:User {userId: 10})-[r:RATED]->(:Movie)
WHERE r.rating >= 4
WITH u, percentileDisc(r.timestamp, 0.8) AS split
MATCH (u)-[r:RATED]->(known:Movie)
WHERE r.rating >= 4 AND r.timestamp <= split
WITH u, split, collect(known) AS knownMovies
MATCH (u)-[r:RATED]->(hidden:Movie)
WHERE r.rating >= 4 AND r.timestamp > split
WITH u, knownMovies, collect(hidden) AS hiddenMovies
UNWIND knownMovies AS km
MATCH (km)<-[r2:RATED]-(peer:User)
WHERE r2.rating >= 4 AND peer <> u
WITH u, knownMovies, hiddenMovies, peer, count(*) AS common
WHERE common >= 5
WITH u, knownMovies, hiddenMovies, peer ORDER BY common DESC LIMIT 50
MATCH (peer)-[r3:RATED]->(rec:Movie)
WHERE r3.rating >= 4 AND NOT rec IN knownMovies
WITH u, hiddenMovies, rec, count(DISTINCT peer) AS votes
ORDER BY votes DESC
WITH u, hiddenMovies, collect(rec)[0..10] AS top10
RETURN u.userId AS user, size(hiddenMovies) AS hidden,
       size([m IN top10 WHERE m IN hiddenMovies]) AS hits;


// --- Запит 5б. Baseline: рекомендація за популярністю, без персоналізації ---
MATCH (u:User {userId: 10})-[r:RATED]->(:Movie)
WHERE r.rating >= 4
WITH u, percentileDisc(r.timestamp, 0.8) AS split
MATCH (u)-[r:RATED]->(known:Movie)
WHERE r.rating >= 4 AND r.timestamp <= split
WITH u, split, collect(known) AS knownMovies
MATCH (u)-[r:RATED]->(hidden:Movie)
WHERE r.rating >= 4 AND r.timestamp > split
WITH u, knownMovies, collect(hidden) AS hiddenMovies
MATCH (pop:Movie)<-[pr:RATED]-(:User)
WHERE pr.rating >= 4 AND NOT pop IN knownMovies
WITH u, hiddenMovies, pop, count(*) AS popularity
ORDER BY popularity DESC
WITH u, hiddenMovies, collect(pop)[0..10] AS top10
RETURN u.userId AS user, size(hiddenMovies) AS hidden,
       size([m IN top10 WHERE m IN hiddenMovies]) AS hits;


// --- Запит 6. Найкоротший ланцюжок між двома користувачами ---
MATCH (u1:User {userId: 1}), (u2:User {userId: 5000})
MATCH path = shortestPath((u1)-[:RATED*..6]-(u2))
RETURN length(path) AS path_length,
       [n IN nodes(path) |
          CASE WHEN n:User THEN 'User ' + toString(n.userId)
               ELSE n.title END] AS chain;
