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


// --- Запит 6. Найкоротший ланцюжок між двома користувачами ---
MATCH (u1:User {userId: 1}), (u2:User {userId: 5000})
MATCH path = shortestPath((u1)-[:RATED*..6]-(u2))
RETURN length(path) AS path_length,
       [n IN nodes(path) |
          CASE WHEN n:User THEN 'User ' + toString(n.userId)
               ELSE n.title END] AS chain;
