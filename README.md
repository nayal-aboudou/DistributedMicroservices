# Distributed Microservices

A small product and order API split into microservices, with an API gateway in front. It exists in two versions, one on Cassandra and one on PostgreSQL. Student project for the NoSQL course at ENSIAS (Rabat), April 2025. We were a team of four, and I built most of it.

```mermaid
flowchart LR
  client([Client]) --> gateway[API gateway<br/>Ocelot]
  gateway -- /products --> p1[ProductService]
  gateway -- /orders --> o1[OrderService]
  gateway -- /sql/products --> p2[ProductService-SQL]
  gateway -- /sql/orders --> o2[OrderService-SQL]
  p1 --> cassandra[(Cassandra)]
  o1 --> cassandra
  p2 --> postgres[(PostgreSQL)]
  o2 --> postgres
```

**Tools:** C# and .NET 7, Ocelot, Cassandra 4.1, PostgreSQL 16 with Entity Framework Core, Docker, Kubernetes, GitHub Actions, k6.

## Run it

You need Docker. Start one version at a time, because both use the same ports.

```
docker compose up -d --build
bash tests/smoke.sh http://localhost:5000
```

For PostgreSQL:

```
docker compose down
docker compose -f docker-compose.sql.yml up -d --build
bash tests/smoke.sh http://localhost:5000/sql
```

The gateway answers on port 5000. ProductService shows its Swagger page on port 5001, and OrderService on port 5002.

## The API

| Method | Path | What it does |
|---|---|---|
| GET, POST | `/products` | List or create products, in Cassandra |
| GET, POST | `/orders` | List or create orders, in Cassandra |
| GET, POST | `/sql/products` | The same, in PostgreSQL |
| GET, POST | `/sql/orders` | The same, in PostgreSQL |

```
curl -H "Content-Type: application/json" -d '{"name": "Keyboard", "price": 25}' http://localhost:5000/products
```

## Automatic check

`tests/smoke.sh` creates a product and an order through the gateway, then reads them back. GitHub Actions builds both versions and runs this script on each push.

## Kubernetes

`k8s/` holds the gateway, the ingress and the automatic scaling. `k8s/cassandra/` and `k8s/postgres/` hold the services and the database of each version.

```
docker compose build
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/ -f k8s/cassandra/
kubectl port-forward -n distributed-microservices svc/apigateway 5000:80
```

The services scale up when they use more than half of the CPU they ask for. This needs [metrics-server](https://github.com/kubernetes-sigs/metrics-server) in the cluster.

## Load tests, and what they do not show

We simulated up to 200 users for two minutes with k6, on Othmane's PC. The SQL version ran on PostgreSQL 14 at that time.

| Request | Requests | Per second | 95 % answered within | Failures |
|---|---|---|---|---|
| GET `/products` (Cassandra) | 64,366 | 536 | 18 ms | 0 % |
| GET `/sql/products` (PostgreSQL) | 63,244 | 526 | 29 ms | 0 % |

**These numbers do not say which database is faster**, for two reasons:

- the product table was empty, so the databases had almost nothing to do;
- each simulated user waits 0.2 seconds between two requests, so the script sets the rate, not the databases.

They do show that the gateway and the services handle this load without an error. A fair comparison would need the same data in both databases, and tests for writes too.

The scripts are in `benchmark/`:

```
docker run --rm -i -e BASE_URL=http://host.docker.internal:5000 grafana/k6 run - < benchmark/no_sql_test.js
```

## Known limits

- Cassandra runs on a single node with one copy of the data. The project does not show how it survives a failure.
- OrderService does not check that the product exists.
- The two PostgreSQL services create their tables in the same database when they start. If they start at the same moment, one of them can stop. Docker Compose then starts it again.
- Lists have no pages: `GET /products` returns everything.
- Products and orders can be created and listed, but not changed or deleted.
- .NET 7 no longer receives security updates. A real service should move to a supported version.
- Passwords in the files are for local use only.

## Team

- **Nayal Aboudou Ahamada:** the gateway, the services, Docker, Kubernetes and GitHub Actions
- **Souad Bouzgaou, Fatima Mabrouk and Othmane Zrioual:** smaller contributions, including the PC used for the load tests

The older commits carry my former GitHub name, Feyzan31.
