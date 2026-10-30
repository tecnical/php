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

## Avisos Importantes

**Essas imagens são destinadas exclusivamente ao desenvolvimento.** Elas incluem uma ampla gama de extensões PHP instaladas para facilitar o desenvolvimento e testes, mas muitas dessas extensões podem ser desnecessárias para a maioria das aplicações e podem abrir brechas de segurança se usadas em produção.

Ao colocar a aplicação em produção, o desenvolvedor deve gerar sua própria imagem Docker contendo **apenas as extensões necessárias** para a sua aplicação específica. Isso reduz o tamanho da imagem, melhora a performance e aumenta a segurança, evitando vulnerabilidades em extensões não utilizadas.

Para criar uma imagem de produção personalizada, edite o `Dockerfile` correspondente removendo extensões desnecessárias e ajustando as configurações conforme as necessidades da aplicação.

### Versões e suporte do PHP

Versões atuais incluídas nas imagens, verificadas em 21/10/2026:

| Imagem | Versão PHP | Base Alpine | Repositório dos pacotes PHP | Suporte oficial do PHP |
| --- | --- | --- | --- | --- |
| `php85` | 8.5.12 | 3.24.2 | Alpine 3.24 (estável) | Suportado |
| `php84` | 8.4.27 | 3.24.2 | Alpine 3.24 (estável) | Suportado |
| `php83` | 8.3.36 | 3.24.2 | Alpine 3.24 (estável) | Suportado |
| `php82` | 8.2.34 | 3.24.2 | Alpine `edge/main` e `edge/testing` | Aguardando pacote Alpine corrigido |
| `php81` | 8.1.34 | 3.24.2 | Alpine 3.19 (estável) | Encerrado em 31/12/2025 |

As versões PHP 8.3 a 8.5 são instaladas dos repositórios estáveis do Alpine 3.24. Em 21/10/2026, esses repositórios já fornecem PHP 8.3.36, 8.4.27 e 8.5.12, que corrigem as CVEs críticas CVE-2026-109618 e CVE-2026-109619. O pacote PHP 8.2 do Alpine `edge/testing` ainda está na versão 8.2.34, enquanto a versão corrigida 8.2.35 já foi lançada pelo projeto PHP. Por segurança, o build de `php82` falha até o Alpine disponibilizar o pacote corrigido; imagens 8.2 existentes não recebem a correção automaticamente e não devem ser consideradas seguras. O PHP 8.1.34 só está disponível nos repositórios Alpine 3.19 e essa série do PHP não recebe mais correções de segurança. Recomenda-se migrar aplicações PHP 8.1 para uma série com suporte oficial.

As CVEs CVE-2026-115557, CVE-2026-111497, CVE-2026-92392, CVE-2026-92387, CVE-2026-92386, CVE-2026-87866, CVE-2026-86410, CVE-2026-86411, CVE-2026-86409 e CVE-2026-86412 afetam componentes do sistema (Python, Brotli e curl), não o runtime PHP. A CVE-2026-87866 é específica de builds do curl que usam wolfSSL; o Alpine compila o curl com OpenSSL. Em 30/10/2026, o Alpine 3.24 publica versões corrigidas dos demais componentes afetados: python3 3.14.10-r1, brotli 1.2.1-r0 e curl 8.23.0-r0. Os Dockerfiles `php84` e `php85` agora atualizam os pacotes da imagem-base durante o build. As imagens publicadas anteriormente continuam contendo os pacotes antigos até serem reconstruídas e publicadas novamente; as imagens Laravel derivadas também precisam ser reconstruídas.

As versões da tabela representam os pacotes disponíveis quando foram verificadas; como os pacotes não estão fixados por versão no `apk add`, novas compilações podem receber atualizações publicadas nos repositórios. Consulte também as [versões suportadas oficialmente pelo PHP](https://www.php.net/supported-versions.php) e os [lançamentos do PHP](https://www.php.net/releases/).

## Contribuição

Sinta-se à vontade para contribuir com melhorias, correções ou novas versões. Abra uma issue ou pull request no repositório.

## Licença

Este projeto está licenciado sob a [MIT License](LICENSE).