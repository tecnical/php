# Imagens Docker para PHP

Este repositório contém imagens Docker para diferentes versões do PHP (8.1 a 8.5), incluindo configurações otimizadas para desenvolvimento de aplicações Laravel. As imagens são organizadas em pastas separadas por versão e tipo de configuração.

## Estrutura do Projeto

- `php81/`, `php82/`, `php83/`, `php84/`, `php85/`: Imagens básicas do PHP para cada versão.
- `php81-laravel/`, `php82-laravel/`, etc.: Imagens específicas para aplicações Laravel, com subpastas:
  - `dev/`: Configurações para ambiente de desenvolvimento.
  - `prod/`: Configurações para ambiente de produção (mais leves).

Cada pasta contém um `Dockerfile` e outros arquivos de configuração necessários, como `php.ini`, `supervisord.ini`, etc.

## Como Usar

1. Navegue até a pasta da versão e configuração desejada. Por exemplo, para PHP 8.1 com Laravel em desenvolvimento:
   ```
   cd php81-laravel/dev
   ```

2. Construa a imagem Docker:
   ```
   docker build -t minha-imagem-php .
   ```

3. Execute um container com a imagem:
   ```
   docker run -it --rm minha-imagem-php
   ```

Para aplicações Laravel, você pode integrar essas imagens em um `docker-compose.yml` para orquestrar serviços como banco de dados, web server, etc.

## Scanner de vulnerabilidades

O script [`scripts/scan-vulnerabilities.sh`](scripts/scan-vulnerabilities.sh) usa o [Trivy](https://trivy.dev/) para verificar as imagens PHP 8.4 e 8.5. Ele grava um JSON bruto do Trivy e um relatório Markdown com a versão instalada, a versão corrigida (quando disponível) e sugestões de correção em `reports/security/<data>/`.

O scanner pode ser executado inteiramente com Docker Compose; não é necessário instalar Trivy, `jq` ou Bash na máquina. O serviço usa o socket do Docker somente para acessar as imagens locais e, opcionalmente, construí-las.

```bash
# Verificar imagens já construídas localmente
docker compose -f docker-compose.security.yml run --rm --build vulnerability-scan

# Construir as imagens, incluir as variantes Laravel e falhar em HIGH/CRITICAL
docker compose -f docker-compose.security.yml run --rm --build vulnerability-scan \
  --build --include-laravel --fail-on-vuln
```

Para separar execuções, informe um identificador para o diretório do relatório:

```bash
REPORT_TIMESTAMP=$(date -u +%Y%m%dT%H%M%SZ) \
  docker compose -f docker-compose.security.yml run --rm --build vulnerability-scan
```

O `docker-compose.security.yml` monta `/var/run/docker.sock`; portanto, o container tem acesso equivalente ao usuário que controla o daemon Docker local.

Os relatórios gerados são ignorados pelo Git para não armazenar resultados temporários no repositório. Use `--output-dir` para escolher outro local caso queira versionar ou publicar um relatório.

### Testes de vulnerabilidade

O teste padrão verifica as imagens locais `publiocavalcante/php:8.4` e `publiocavalcante/php:8.5` em todas as severidades conhecidas. Para garantir que o teste use uma versão atualizada da imagem-base, execute com `--build`:

```bash
docker compose -f docker-compose.security.yml run --rm --build vulnerability-scan --build
```

O resultado de cada imagem contém:

- arquivo JSON original produzido pelo Trivy;
- relatório Markdown com CVE, severidade, pacote afetado, versão instalada e versão corrigida;
- sugestões para atualizar o pacote, reconstruir a imagem ou remover componentes desnecessários.

Para testar também as imagens Laravel:

```bash
docker compose -f docker-compose.security.yml run --rm --build vulnerability-scan \
  --build --include-laravel
```

Em pipelines de CI, use `--fail-on-vuln`. O comando retorna código de saída `1` quando encontrar vulnerabilidades HIGH ou CRITICAL, permitindo interromper o pipeline até que elas sejam corrigidas:

```bash
docker compose -f docker-compose.security.yml run --rm --build vulnerability-scan \
  --build --fail-on-vuln
```

Vulnerabilidades sem versão corrigida podem ser incluídas no relatório para acompanhamento. Para omiti-las, acrescente `--ignore-unfixed`. A correção recomendada deve ser aplicada no Dockerfile ou na configuração da imagem e validada executando o teste novamente.

## Avisos Importantes

**Essas imagens são destinadas exclusivamente ao desenvolvimento.** Elas incluem uma ampla gama de extensões PHP instaladas para facilitar o desenvolvimento e testes, mas muitas dessas extensões podem ser desnecessárias para a maioria das aplicações e podem abrir brechas de segurança se usadas em produção.

Ao colocar a aplicação em produção, o desenvolvedor deve gerar sua própria imagem Docker contendo **apenas as extensões necessárias** para a sua aplicação específica. Isso reduz o tamanho da imagem, melhora a performance e aumenta a segurança, evitando vulnerabilidades em extensões não utilizadas.

Para criar uma imagem de produção personalizada, edite o `Dockerfile` correspondente removendo extensões desnecessárias e ajustando as configurações conforme as necessidades da aplicação.

### Versões e suporte do PHP

Versões atuais incluídas nas imagens, verificadas em 29/11/2026:

| Imagem | Versão PHP | Base Alpine | Repositório dos pacotes PHP | Suporte oficial do PHP |
| --- | --- | --- | --- | --- |
| `php85` | 8.5.13 | 3.24.4 | Alpine 3.24 (estável) | Suportado |
| `php84` | 8.4.28 | 3.24.4 | Alpine 3.24 (estável) | Suportado |
| `php83` | 8.3.37 | 3.24.4 | Alpine 3.24 (estável) | Suportado |
| `php82` | 8.2.36 | 3.24.4 | Alpine `edge/main` e `edge/testing` | Suportado |
| `php81` | 8.1.34-r0 | 3.24.4 | Alpine 3.19 (estável) | Encerrado em 31/12/2025 |

As versões PHP 8.3 a 8.5 são instaladas dos repositórios estáveis do Alpine 3.24. Em 29/11/2026, esses repositórios fornecem PHP 8.3.37, 8.4.28 e 8.5.13. O pacote PHP 8.2 corrigido (8.2.36) está disponível no Alpine `edge/testing`, e o build valida essa versão mínima antes de concluir. O PHP 8.1.34-r0 só está disponível no repositório Alpine 3.19 e essa série do PHP não recebe mais correções de segurança. Recomenda-se migrar aplicações PHP 8.1 para uma série com suporte oficial.

As CVEs CVE-2026-115557, CVE-2026-111497, CVE-2026-92392, CVE-2026-92387, CVE-2026-92386, CVE-2026-87866, CVE-2026-86410, CVE-2026-86411, CVE-2026-86409 e CVE-2026-86412 afetam componentes do sistema (Python, Brotli e curl), não o runtime PHP. A CVE-2026-87866 é específica de builds do curl que usam wolfSSL; o Alpine compila o curl com OpenSSL. Em 30/10/2026, o Alpine 3.24 publica versões corrigidas dos demais componentes afetados: python3 3.14.10-r1, brotli 1.2.1-r0 e curl 8.23.0-r0. Os Dockerfiles `php84` e `php85` agora atualizam os pacotes da imagem-base durante o build. As imagens publicadas anteriormente continuam contendo os pacotes antigos até serem reconstruídas e publicadas novamente; as imagens Laravel derivadas também precisam ser reconstruídas.

As versões da tabela representam os pacotes disponíveis quando foram verificadas; como os pacotes não estão fixados por versão no `apk add`, novas compilações podem receber atualizações publicadas nos repositórios. Consulte também as [versões suportadas oficialmente pelo PHP](https://www.php.net/supported-versions.php) e os [lançamentos do PHP](https://www.php.net/releases/).

## Contribuição

Sinta-se à vontade para contribuir com melhorias, correções ou novas versões. Abra uma issue ou pull request no repositório.

## Licença

Este projeto está licenciado sob a [MIT License](LICENSE).
