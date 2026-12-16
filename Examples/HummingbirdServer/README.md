# Hummingbird example

A small Hummingbird 2 server that uses `JSONHummingbird` for `application/json`.

| Route | What it shows |
|---|---|
| `GET /health` | Plain text, unchanged |
| `POST /echo` | Exact JSON in and out: large integers and long decimals keep their digits |
| `POST /products` | A `Codable` model decoded and encoded by Swift-JSON |
| `POST /products/validated` | Exact JSON checked against [`Content/product.schema.json`](Content/product.schema.json) |

Run it from this directory, so that the schema file is found:

```sh
swift run HummingbirdJSONExample        # 127.0.0.1:8080, set JSONHUMMINGBIRD_PORT to change
curl -X POST -H 'content-type: application/json' \
     --data '{"id":9007199254740993}' localhost:8080/echo
curl -X POST -H 'content-type: application/json' \
     --data @Content/product.json localhost:8080/products/validated
curl -i -X POST -H 'content-type: application/json' \
     --data '{"name":""}' localhost:8080/products/validated     # 422
```
