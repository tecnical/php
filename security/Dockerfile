FROM aquasec/trivy:0.57.1 AS trivy

FROM docker:cli

COPY --from=trivy /usr/local/bin/trivy /usr/local/bin/trivy

RUN apk add --no-cache bash jq

WORKDIR /workspace
ENTRYPOINT ["/workspace/scripts/scan-vulnerabilities.sh"]
