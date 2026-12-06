#!/usr/bin/env bash
set -Eeuo pipefail

# Scan the PHP 8.4/8.5 images with Trivy and create both machine-readable and
# human-readable reports. The script does not push images to a registry.

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TIMESTAMP="$(date -u +%Y%m%dT%H%M%SZ)"
OUTPUT_DIR="${OUTPUT_DIR:-${ROOT_DIR}/reports/security/${TIMESTAMP}}"
SEVERITIES="${SEVERITIES:-UNKNOWN,LOW,MEDIUM,HIGH,CRITICAL}"
BUILD_IMAGES=0
INCLUDE_LARAVEL=0
FAIL_ON_VULN=0
IGNORE_UNFIXED=0

usage() {
  cat <<'EOF'
Uso: scripts/scan-vulnerabilities.sh [opções]

Opções:
  --build              Constrói as imagens antes do scan (sem fazer push).
  --include-laravel    Inclui php84/85-laravel/dev e /prod.
  --fail-on-vuln       Retorna código 1 se encontrar HIGH ou CRITICAL.
  --ignore-unfixed     Ignora vulnerabilidades sem versão corrigida.
  --output-dir DIR     Diretório dos relatórios.
  --severity LIST      Severidades separadas por vírgula.
  -h, --help           Mostra esta ajuda.

Exemplo:
  scripts/scan-vulnerabilities.sh --build --include-laravel --fail-on-vuln
EOF
}

while (($#)); do
  case "$1" in
    --build) BUILD_IMAGES=1 ;;
    --include-laravel) INCLUDE_LARAVEL=1 ;;
    --fail-on-vuln) FAIL_ON_VULN=1 ;;
    --ignore-unfixed) IGNORE_UNFIXED=1 ;;
    --output-dir) OUTPUT_DIR="${2:?Informe um diretório para --output-dir}"; shift ;;
    --severity) SEVERITIES="${2:?Informe a lista para --severity}"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Opção desconhecida: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

command -v docker >/dev/null || { echo "Erro: docker não encontrado." >&2; exit 127; }
command -v trivy >/dev/null || { echo "Erro: trivy não encontrado. Instale-o em https://trivy.dev/" >&2; exit 127; }
command -v jq >/dev/null || { echo "Erro: jq não encontrado." >&2; exit 127; }

mkdir -p "${OUTPUT_DIR}"

declare -a IMAGES=(
  "publiocavalcante/php:8.4|${ROOT_DIR}/php84"
  "publiocavalcante/php:8.5|${ROOT_DIR}/php85"
)

if ((INCLUDE_LARAVEL)); then
  IMAGES+=(
    "publiocavalcante/php:8.4-laravel-dev|${ROOT_DIR}/php84-laravel/dev"
    "publiocavalcante/php:8.4-laravel-prod|${ROOT_DIR}/php84-laravel/prod"
    "publiocavalcante/php:8.5-laravel-dev|${ROOT_DIR}/php85-laravel/dev"
    "publiocavalcante/php:8.5-laravel-prod|${ROOT_DIR}/php85-laravel/prod"
  )
fi

SUMMARY_FILE="${OUTPUT_DIR}/SUMMARY.md"
{
  echo "# Relatório de vulnerabilidades"
  echo
  echo "- **Data (UTC):** ${TIMESTAMP}"
  echo "- **Scanner:** Trivy"
  echo "- **Severidades:** ${SEVERITIES}"
  echo
} > "${SUMMARY_FILE}"

overall_vulnerabilities=0
for entry in "${IMAGES[@]}"; do
  IFS='|' read -r image context <<< "${entry}"
  report_name="${image//[:\/]/-}"
  json_report="${OUTPUT_DIR}/${report_name}.json"
  markdown_report="${OUTPUT_DIR}/${report_name}.md"

  if ((BUILD_IMAGES)); then
    echo "Construindo ${image}..."
    docker build --pull -t "${image}" "${context}"
  fi

  echo "Verificando ${image}..."
  trivy_args=(image --format json --output "${json_report}" --severity "${SEVERITIES}")
  ((IGNORE_UNFIXED)) && trivy_args+=(--ignore-unfixed)
  trivy "${trivy_args[@]}" "${image}"

  jq --arg image "${image}" --arg generated "${TIMESTAMP}" '
    def vulns: [(.Results // [])[] | (.Vulnerabilities // [])[]];
    (vulns) as $v |
    "# Scanner Trivy: \($image)\n\n" +
    "- **Gerado (UTC):** \($generated)\n" +
    "- **Vulnerabilidades encontradas:** \($v | length)\n\n" +
    (if ($v | length) == 0 then
      "## Resultado\n\nNenhuma vulnerabilidade foi encontrada nas severidades selecionadas.\n"
    else
      "## Recomendações\n\n" +
      "1. Reconstrua a imagem com `docker build --pull` para receber as correções mais recentes do Alpine e dos pacotes PHP.\n" +
      "2. Para cada item abaixo, atualize o pacote para a **versão corrigida** indicada e publique uma nova imagem.\n" +
      "3. Quando não houver versão corrigida, avalie atualizar a imagem-base, remover o pacote/extensão ou acompanhar o advisory.\n\n" +
      "## Detalhes\n\n| ID | Severidade | Pacote | Versão instalada | Versão corrigida | Título |\n|---|---|---|---|---|---|\n" +
      ( $v[] | "| \(.VulnerabilityID) | \(.Severity) | \(.PkgName) | \(.InstalledVersion) | \(.FixedVersion // "Não disponível") | \((.Title // "Sem título") | gsub("\\|"; "\\\\|")) |\n" )
    end)
  ' "${json_report}" > "${markdown_report}"

  count="$(jq '[.Results // [] | .[] | (.Vulnerabilities // []) | length] | add // 0' "${json_report}")"
  blocking_count="$(jq '[.Results // [] | .[] | (.Vulnerabilities // [])[] | select(.Severity == "HIGH" or .Severity == "CRITICAL")] | length' "${json_report}")"
  overall_vulnerabilities=$((overall_vulnerabilities + count))
  {
    echo "## ${image}"
    echo
    echo "- JSON: [${report_name}.json](./${report_name}.json)"
    echo "- Markdown: [${report_name}.md](./${report_name}.md)"
    echo "- Vulnerabilidades: ${count}"
    echo "- HIGH/CRITICAL: ${blocking_count}"
    echo
  } >> "${SUMMARY_FILE}"
done

echo "Relatórios gravados em: ${OUTPUT_DIR}"
echo "Total de vulnerabilidades: ${overall_vulnerabilities}"

if ((FAIL_ON_VULN)); then
  blocking_total="$(find "${OUTPUT_DIR}" -maxdepth 1 -name '*.json' -type f -print0 | xargs -0 -r jq -r '[.Results // [] | .[] | (.Vulnerabilities // [])[] | select(.Severity == "HIGH" or .Severity == "CRITICAL")] | length' | awk '{ total += $1 } END { print total + 0 }')"
  if ((blocking_total > 0)); then
    exit 1
  fi
fi
