# Simulação de Ataques de Força Bruta e Medidas de Prevenção

## Desafio DIO: Kali Linux e Medusa

Este repositório documenta a execução de um desafio prático proposto pela **Digital Innovation One (DIO)**, focado na simulação de ataques de força bruta em um ambiente controlado. O objetivo principal foi aplicar os conhecimentos adquiridos sobre o **Kali Linux**, a ferramenta **Medusa** e outros utilitários de segurança para demonstrar a compreensão dos riscos e das medidas de mitigação necessárias.

A ideia central é ir além da simples execução de comandos, documentando o processo de forma detalhada, com reflexões sobre as vulnerabilidades encontradas e as melhores práticas de segurança.

---

## Configuração do Ambiente

Para a realização dos testes, foi configurado um ambiente de laboratório isolado, utilizando máquinas virtuais (VMs) no VirtualBox.

| VM | Sistema Operacional | Endereço IP (Rede Host-Only) | Função |
| :--- | :--- | :--- | :--- |
| **Atacante** | Kali Linux (2024.x) | `192.168.56.101` | Plataforma de testes de penetração. |
| **Alvo** | Metasploitable 2 | `192.168.56.102` | Sistema intencionalmente vulnerável. |
| **Alvo Web** | DVWA (hospedado no Metasploitable 2) | `192.168.56.102` | Aplicação web vulnerável para testes de login. |

A comunicação entre as VMs foi estabelecida através de uma **Rede Interna (Host-Only)**, garantindo que os ataques simulados não afetassem a rede externa ou outros dispositivos.

---

## Cenários de Ataque Simulados

Foram explorados três cenários distintos, utilizando diferentes serviços e técnicas de ataque de força bruta.

### 1. Ataque de Força Bruta em Serviço FTP (Medusa)

O serviço FTP (File Transfer Protocol) do Metasploitable 2 é conhecido por ser um alvo fácil devido às suas configurações padrão e credenciais fracas.

#### Comandos Utilizados

O ataque foi realizado utilizando a ferramenta **Medusa**, que permite testar múltiplas combinações de usuário e senha contra diversos protocolos.

```bash
medusa -H 192.168.56.102 -u userlist.txt -P passlist_medium.txt -M ftp -O ftp_results.txt
```

- **`-H 192.168.56.102`**: Define o host alvo.
- **`-u userlist.txt`**: Arquivo contendo a lista de nomes de usuário (ver seção [Wordlists](#wordlists)).
- **`-P passlist_medium.txt`**: Arquivo contendo a lista de senhas (ver seção [Wordlists](#wordlists)).
- **`-M ftp`**: Especifica o módulo de ataque (FTP).
- **`-O ftp_results.txt`**: Salva o resultado do ataque em um arquivo.

#### Resultado e Credenciais Encontradas

O ataque foi bem-sucedido, identificando as seguintes credenciais válidas:

| Usuário | Senha |
| :--- | :--- |
| `msfadmin` | `msfadmin` |
| `user` | `user` |

> A facilidade em quebrar as credenciais do FTP demonstra a importância de desabilitar usuários padrão e impor políticas de senhas fortes, especialmente em serviços que expõem dados.

### 2. Password Spraying em Serviço SMB (smbclient + Wordlist)

O ataque de *Password Spraying* é uma técnica onde uma única senha comum é testada contra uma grande lista de usuários. Isso é menos propenso a travar contas (lockout) do que o ataque de força bruta tradicional.

#### Enumeração de Usuários

Antes do ataque, foi realizada uma enumeração para obter uma lista de usuários válidos no serviço SMB (Server Message Block).

```bash
nmap -p 445 --script smb-enum-users 192.168.56.102
```

#### Comandos Utilizados

Com a lista de usuários em mãos, o ataque de *password spraying* foi simulado usando o `smbclient` em um *loop* simples, testando a senha comum `password123` contra cada usuário.

```bash
for user in $(cat smb_users.txt); do
    echo "Testando usuário: $user"
    smbclient //192.168.56.102/IPC\$ -U $user%password123 -c 'ls' 2>/dev/null | grep 'NT_STATUS_ACCESS_DENIED'
    if [ $? -ne 0 ]; then
        echo "Credencial Válida Encontrada: $user:password123"
    fi
done
```

#### Resultado e Credenciais Encontradas

O script identificou que a senha `password123` era válida para o usuário `user`.

> Em ambientes corporativos, o *password spraying* é uma ameaça real. Muitas vezes, a senha padrão de um sistema legado ou de um novo funcionário não é alterada, tornando-se um ponto de entrada crítico. A prevenção aqui passa por políticas de senhas complexas e autenticação multifator (MFA).

### 3. Automação de Login Web (DVWA - Low Security)

O desafio também incluiu a simulação de um ataque de força bruta em um formulário de login web, utilizando a aplicação **DVWA (Damn Vulnerable Web Application)** no nível de segurança *Low*.

#### Ferramenta Utilizada: Hydra

Para este cenário, utilizei o **Hydra**, uma ferramenta robusta para ataques de força bruta em diversos protocolos, incluindo HTTP POST.

```bash
hydra -L userlist.txt -P passlist_small.txt 192.168.56.102 http-post-form "/dvwa/login.php:username=^USER^&password=^PASS^&Login=Login:Login failed" -V
```

- **`/dvwa/login.php`**: O caminho do formulário de login.
- **`username=^USER^&password=^PASS^&Login=Login`**: Os campos do formulário a serem preenchidos.
- **`Login failed`**: A *string* de erro que indica uma tentativa de login malsucedida.

#### Resultado e Credenciais Encontradas

O Hydra conseguiu identificar as credenciais de login do DVWA: `admin:password`.

---

## Wordlists e Scripts

Para a realização dos ataques, foram criadas wordlists simples e scripts de apoio, que estão disponíveis na pasta `/assets`.

### Wordlists

| Arquivo | Conteúdo | Uso |
| :--- | :--- | :--- |
| `userlist.txt` | Lista de usuários comuns (`msfadmin`, `user`, `admin`, `test`, etc.) | FTP e Web Login |
| `passlist_small.txt` | Senhas fracas e comuns (`123456`, `password`, `admin`, etc.) | Web Login (DVWA) |
| `passlist_medium.txt` | Combinação de senhas fracas e senhas padrão de sistemas (`msfadmin`, `password123`, etc.) | FTP |
| `smb_users.txt` | Lista de usuários enumerados no SMB | Password Spraying |

### Scripts

- **`smb_spray.sh`**: Script simples em Bash para automatizar o *password spraying* no SMB (conforme o exemplo acima).

---

## Medidas de Mitigação e Prevenção

A documentação de um ataque de segurança não estaria completa sem a proposição de medidas para mitigar os riscos.

| Vulnerabilidade | Medida de Mitigação Proposta |
| :--- | :--- |
| **Credenciais Padrão/Fracas** | Implementação de uma política de senhas fortes, com requisitos de complexidade (letras maiúsculas, minúsculas, números, caracteres especiais) e comprimento mínimo (idealmente 12+ caracteres). |
| **Serviços Expostos (FTP, SMB)** | Desabilitar serviços desnecessários. Para serviços essenciais, restringir o acesso apenas a IPs confiáveis (firewall) e utilizar protocolos seguros (SFTP, SSH, HTTPS). |
| **Lockout de Contas** | Configurar o sistema para bloquear temporariamente uma conta após um número limitado de tentativas de login malsucedidas (ex: 5 tentativas em 5 minutos). |
| **Ataques Web (DVWA)** | Implementar *CAPTCHAs* ou mecanismos de limitação de taxa (*rate limiting*) no formulário de login para dificultar a automação. Utilizar *Web Application Firewalls (WAF)*. |
| **Autenticação** | Implementar a **Autenticação Multifator (MFA)** em todos os serviços críticos. Esta é a defesa mais eficaz contra ataques de força bruta. |

---

## Finalização

Este desafio reforçou a importância da mentalidade de segurança. A simulação de ataques em um ambiente controlado é uma ferramenta poderosa para entender como os invasores operam e, mais importante, como podemos construir defesas mais robustas.

> "A segurança não é um produto, mas um processo." - Bruce Schneier.

O aprendizado com o Kali Linux e ferramentas como Medusa, Hydra e Nmap é fundamental para qualquer profissional que busca atuar na área de *Defensive Security* (Blue Team) ou *Offensive Security* (Red Team).

---

## Recursos e Referências

- [Kali Linux – Site Oficial](https://www.kali.org/)
- [Medusa – Documentação Oficial](http://foofus.net/goons/jmk/medusa/medusa.html)
- [Hydra – GitHub](https://github.com/vanhauser-thc/thc-hydra)
- [Metasploitable 2 – Download](https://docs.rapid7.com/metasploit/metasploitable-2/)
- [DVWA – Damn Vulnerable Web Application](http://www.dvwa.co.uk/)
- [Nmap – Manual Oficial](https://nmap.org/book/man.html)
