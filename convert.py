import csv
import os

SRC = "ml-1m"
DST = "import"

os.makedirs(DST, exist_ok=True)

# movies.dat: MovieID::Title::Genres
with open(f"{SRC}/movies.dat", encoding="latin-1") as f_in, \
     open(f"{DST}/movies.csv", "w", newline="", encoding="utf-8") as f_out:
    writer = csv.writer(f_out)
    writer.writerow(["movieId", "title", "genres"])
    for line in f_in:
        parts = line.strip().split("::")
        writer.writerow(parts)

# ratings.dat: UserID::MovieID::Rating::Timestamp
with open(f"{SRC}/ratings.dat", encoding="latin-1") as f_in, \
     open(f"{DST}/ratings.csv", "w", newline="", encoding="utf-8") as f_out:
    writer = csv.writer(f_out)
    writer.writerow(["userId", "movieId", "rating", "timestamp"])
    for line in f_in:
        parts = line.strip().split("::")
        writer.writerow(parts)

# users.dat: UserID::Gender::Age::Occupation::Zip
with open(f"{SRC}/users.dat", encoding="latin-1") as f_in, \
     open(f"{DST}/users.csv", "w", newline="", encoding="utf-8") as f_out:
    writer = csv.writer(f_out)
    writer.writerow(["userId", "gender", "age", "occupation"])
    for line in f_in:
        parts = line.strip().split("::")
        writer.writerow(parts[:4])

for name in ("movies", "ratings", "users"):
    path = f"{DST}/{name}.csv"
    with open(path, encoding="utf-8") as f:
        rows = sum(1 for _ in f) - 1
    print(f"{name}.csv: {rows} рядків")
