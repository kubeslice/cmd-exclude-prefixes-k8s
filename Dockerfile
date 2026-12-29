FROM --platform=$BUILDPLATFORM golang:1.26.12 as go
ARG TARGETOS=linux
ARG TARGETARCH
ENV GOOS=${TARGETOS} GOARCH=${TARGETARCH}
ENV GO111MODULE=on
ENV CGO_ENABLED=0
RUN go install github.com/go-delve/delve/cmd/dlv@v1.28.0 && cp "$(find "$(go env GOPATH)/bin" -name dlv -type f)" /bin/

FROM go as build
WORKDIR /build
COPY go.mod go.sum ./
COPY pkg ./pkg
RUN go build ./pkg/imports
COPY . .
RUN go build -o /bin/exclude-prefixes .

FROM build as test
CMD go test -test.v ./...

FROM test as debug
CMD dlv -l :40000 --headless=true --api-version=2 test -test.v ./...

FROM alpine:3.24 as runtime
RUN apk upgrade --no-cache
COPY --from=build /bin/exclude-prefixes /bin/exclude-prefixes
ENTRYPOINT ["/bin/exclude-prefixes"]
