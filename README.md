# 1. EC2 та SSH

Amazon Linux 2023 на `t2.micro`. Група безпеки дозволяє SSH з однієї IPv4-адреси та відкриває HTTP для браузера.

Перед запуском потрібні AWS CLI v2, Terraform та авторизований AWS-профіль. Виберіть профіль через `AWS_PROFILE`. Регіон за замовчуванням — `us-east-1`. Виберіть регіон, де доступний `t2.micro`. Потрібні локальні команди `ssh` і `ssh-keygen`.

```sh
ssh-keygen -t ed25519 -f ~/.ssh/aws-lab-ec2
export TF_VAR_client_cidr='203.0.113.10/32' # Замініть на свою публічну IPv4-адресу.
terraform init
terraform apply
ssh -i ~/.ssh/aws-lab-ec2 "ec2-user@$(terraform output -raw public_ip)"
```

У SSH-сесії виконайте `hostname && systemctl is-active lab-http`. Зробіть знімок SSH-консолі, а потім відкрийте URL з `terraform output -raw url` і зробіть знімок браузера з адресним рядком.

## Видалення ресурсів

Після демонстрації виконайте `terraform destroy` у цьому каталозі. Виконуйте команду лише для стану цього навчального проєкту.

Для акаунта Free plan, який відхиляє `t2.micro`, використайте `terraform apply -var=instance_type=t3.micro` після перевірки доступності типу в обраному регіоні.

## Підтвердження роботи

- [Браузер](evidence/browser.png)
- [SSH і статус HTTP-сервера](evidence/ssh.png)
