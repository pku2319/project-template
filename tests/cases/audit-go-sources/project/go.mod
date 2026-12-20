module app

go 1.27

require github.com/google/uuid v1.6.0

require (
	github.com/acme/forked v1.0.0
	github.com/acme/local v1.0.0
	github.com/acme/nohash v1.0.0
)

replace (
	github.com/acme/forked v1.0.0 => gopkg.in/yaml.v3 v3.0.0
	github.com/acme/local => ./local
)
