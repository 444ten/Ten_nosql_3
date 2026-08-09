// ============================================================
// ЧАСТИНА 2 — ЗАВАНТАЖЕННЯ ДАНИХ
// ============================================================

// --- 1. Обмеження унікальності (створюють індекс автоматично) ---
CREATE CONSTRAINT user_id_unique IF NOT EXISTS
FOR (u:User) REQUIRE u.userId IS UNIQUE;

CREATE CONSTRAINT movie_id_unique IF NOT EXISTS
FOR (m:Movie) REQUIRE m.movieId IS UNIQUE;

CREATE CONSTRAINT genre_name_unique IF NOT EXISTS
FOR (g:Genre) REQUIRE g.name IS UNIQUE;


// --- 2. Користувачі ---
LOAD CSV WITH HEADERS FROM 'file:///users.csv' AS row
MERGE (u:User {userId: toInteger(row.userId)})
SET u.gender     = row.gender,
    u.age        = toInteger(row.age),
    u.occupation = toInteger(row.occupation);


// --- 3. Фільми (рік витягуємо із заголовка) ---
LOAD CSV WITH HEADERS FROM 'file:///movies.csv' AS row
MERGE (m:Movie {movieId: toInteger(row.movieId)})
SET m.title = row.title,
    m.year  = toInteger(substring(row.title, size(row.title) - 5, 4));


// --- 4. Жанри як окремі вузли + зв'язок HAS_GENRE ---
LOAD CSV WITH HEADERS FROM 'file:///movies.csv' AS row
MATCH (m:Movie {movieId: toInteger(row.movieId)})
UNWIND split(row.genres, '|') AS genreName
MERGE (g:Genre {name: genreName})
MERGE (m)-[:HAS_GENRE]->(g);


// --- 5. Оцінки: 1 000 209 ребер, вантажимо батчами ---
CALL apoc.periodic.iterate(
  "LOAD CSV WITH HEADERS FROM 'file:///ratings.csv' AS row RETURN row",
  "MATCH (u:User  {userId:  toInteger(row.userId)})
   MATCH (m:Movie {movieId: toInteger(row.movieId)})
   MERGE (u)-[r:RATED]->(m)
   SET r.rating    = toInteger(row.rating),
       r.timestamp = toInteger(row.timestamp)",
  {batchSize: 10000, parallel: false}
)
YIELD batches, total, timeTaken, committedOperations, failedOperations
RETURN batches, total, timeTaken, committedOperations, failedOperations;


// --- 6. Індекс за назвою фільму (для інтерактивних запитів) ---
CREATE INDEX movie_title_idx IF NOT EXISTS FOR (m:Movie) ON (m.title);


// --- 7. Демонстрація ефекту індексу: DROP -> PROFILE -> CREATE -> PROFILE ---
DROP INDEX movie_title_idx IF EXISTS;

PROFILE
MATCH (m:Movie {title: 'American Beauty (1999)'})
RETURN m.movieId, m.year;

CREATE INDEX movie_title_idx IF NOT EXISTS FOR (m:Movie) ON (m.title);

// CREATE INDEX асинхронний — без очікування наступний PROFILE
// ще не побачить індекс і покаже той самий NodeByLabelScan
CALL db.awaitIndexes(300);

PROFILE
MATCH (m:Movie {title: 'American Beauty (1999)'})
RETURN m.movieId, m.year;


// --- 8. Перевірка результату ---
MATCH (u:User)  RETURN count(u) AS users;
MATCH (m:Movie) RETURN count(m) AS movies;
MATCH (g:Genre) RETURN count(g) AS genres;
MATCH ()-[r:RATED]->()     RETURN count(r) AS ratings;
MATCH ()-[h:HAS_GENRE]->() RETURN count(h) AS genre_links;
