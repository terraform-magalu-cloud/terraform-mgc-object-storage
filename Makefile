# ==============================================================================
# Makefile — Gerenciamento do ciclo de vida do módulo Terraform MGC Object Storage
# ==============================================================================
# Suporta criação, edição, manutenção (refresh/import/empty-bucket), destruição,
# testes unitários offline (mock_provider) e geração automática de documentação.
#
# Precedência de credenciais (maior -> menor):
#   1. Flags CLI via TF_ARGS (ex.: TF_ARGS='-var="bucket=meu-bucket"')
#   2. Arquivos *.tfvars dentro do diretório alvo (DIR / DIR2)
#   3. Variáveis TF_VAR_* já exportadas no shell (TF_VAR_api_key, TF_VAR_key_pair_id,
#      TF_VAR_key_pair_secret, TF_VAR_region)
#   4. Variáveis MGC_* (MGC_API_KEY, MGC_KEY_PAIR_ID, MGC_KEY_PAIR_SECRET, MGC_REGION)
#   5. Fallback mock UUIDv4 (somente para plan/validate/test; bloqueado por check-creds
#      em apply/refresh/import/destroy/empty-bucket)
#
# Exemplos de uso:
#   make help
#   make init && make validate && make test
#   make apply DIR=examples/default DIR2=""
#   make apply DIR=examples/complete DIR2="" TF_ARGS='-var="bucket=meu-bucket-unico"'
#   make empty-bucket BUCKET=meu-bucket-unico && make destroy DIR=examples/complete DIR2=""
# ==============================================================================

.PHONY: help all init plan apply refresh output import empty-bucket destroy clean fmt validate test docs update-badges pre-commit check-creds

# Credenciais: respeita TF_VAR_* já exportadas, depois MGC_*, e só usa mock UUIDv4 como fallback
# para permitir plan/validate/test sem interrupção interativa.
# Usando TF_VAR_* (em vez de -var=), arquivos *.tfvars e TF_ARGS mantêm precedência normal no Terraform.
MOCK_API_KEY         := 00000000-0000-4000-8000-000000000000
MOCK_KEY_PAIR_ID     := 00000000-0000-4000-8000-000000000001
MOCK_KEY_PAIR_SECRET := 00000000-0000-4000-8000-000000000002

export TF_VAR_api_key         ?= $(or $(MGC_API_KEY),$(MOCK_API_KEY))
export TF_VAR_key_pair_id     ?= $(or $(MGC_KEY_PAIR_ID),$(MOCK_KEY_PAIR_ID))
export TF_VAR_key_pair_secret ?= $(or $(MGC_KEY_PAIR_SECRET),$(MOCK_KEY_PAIR_SECRET))
export TF_VAR_region          ?= $(or $(MGC_REGION),br-se1)

# Diretórios de exemplo onde os comandos do Terraform serão executados.
# Uso: make plan DIR=examples/default
DIR  ?= examples/default
DIR2 ?= examples/complete

# Argumentos extras opcionais para terraform plan/apply/destroy/import
# Ex.: make apply DIR=examples/default TF_ARGS='-var="bucket=meu-bucket-unico"'
TF_ARGS ?=

# Argumentos auxiliares para manutenção (import / empty-bucket)
ADDR   ?= module.default_bucket.mgc_object_storage_buckets.this[0]
BUCKET ?=

help: ## Exibe esta ajuda com todos os targets disponíveis
	@echo "Uso: make <target> [DIR=examples/default] [BUCKET=nome-do-bucket]"
	@echo ""
	@grep -E '^[a-zA-Z0-9_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-16s\033[0m %s\n", $$1, $$2}'

all: docs fmt pre-commit init validate test plan ## Executa pipeline completo (docs, fmt, pre-commit, init, validate, test, plan)

init: ## Inicializa Terraform no módulo raiz e nos exemplos (DIR e DIR2)
	@echo "Inicializando Terraform no módulo raiz e exemplos..."
	terraform init -upgrade
	@if [ -d "$(DIR)" ]; then cd $(DIR) && terraform init -upgrade && cd -; fi
	@if [ -d "$(DIR2)" ]; then cd $(DIR2) && terraform init -upgrade && cd -; fi

plan: ## Gera plano de execução nos exemplos (criação / edição)
	@echo "Gerando plano de execução nos exemplos..."
	@if [ -d "$(DIR)" ]; then cd $(DIR) && terraform plan $(TF_ARGS) && cd -; fi
	@if [ -d "$(DIR2)" ]; then cd $(DIR2) && terraform plan $(TF_ARGS) && cd -; fi

check-creds: ## Verifica se credenciais reais de Object Storage foram informadas antes de apply/destroy
	@if [ ! -f "$(DIR)/terraform.tfvars" ] && [ ! -f "$(DIR)/terraform.tfvars.json" ]; then \
		if [ "$$TF_VAR_key_pair_id" = "$(MOCK_KEY_PAIR_ID)" ] || [ "$$TF_VAR_key_pair_secret" = "$(MOCK_KEY_PAIR_SECRET)" ]; then \
			echo "Erro: credenciais mock em uso. Exporte TF_VAR_key_pair_id e TF_VAR_key_pair_secret (ou MGC_KEY_PAIR_ID e MGC_KEY_PAIR_SECRET) antes de aplicar/destruir."; \
			exit 1; \
		fi; \
	fi

apply: check-creds ## Aplica mudanças (criação e edição) nos exemplos
	@echo "Aplicando mudanças nos exemplos..."
	@if [ -d "$(DIR)" ]; then cd $(DIR) && terraform apply $(TF_ARGS) && cd -; fi
	@if [ -d "$(DIR2)" ]; then cd $(DIR2) && terraform apply $(TF_ARGS) && cd -; fi

refresh: check-creds ## Atualiza o state para detectar drift (manutenção) em DIR
	@echo "Atualizando state (refresh) em $(DIR)..."
	@if [ -d "$(DIR)" ]; then cd $(DIR) && terraform apply -refresh-only $(TF_ARGS) && cd -; fi

output: ## Exibe os outputs do Terraform em DIR
	@if [ -d "$(DIR)" ]; then cd $(DIR) && terraform output && cd -; fi

import: check-creds ## Importa um bucket existente para o state (uso: make import DIR=examples/default BUCKET=meu-bucket [ADDR=...])
	@if [ -z "$(BUCKET)" ]; then echo "Erro: informe BUCKET=<nome-do-bucket>"; exit 1; fi
	@echo "Importando bucket '$(BUCKET)' para '$(ADDR)' em $(DIR)..."
	cd $(DIR) && terraform import $(TF_ARGS) '$(ADDR)' '$(BUCKET)'

empty-bucket: check-creds ## Esvazia objetos, versões antigas e delete markers de um bucket antes do destroy (uso: make empty-bucket BUCKET=meu-bucket)
	@if [ -z "$(BUCKET)" ]; then echo "Erro: informe BUCKET=<nome-do-bucket>"; exit 1; fi
	@echo "Aviso: buckets com Object Lock (COMPLIANCE 1 dia) impedirão remoção até expiração da retenção."
	@bash scripts/empty-bucket.sh "$(BUCKET)" "$$TF_VAR_region"

destroy: check-creds ## Destrói recursos nos exemplos (buckets devem estar vazios e sem versões/delete-markers)
	@echo "Destruindo recursos em $(DIR) e $(DIR2)..."
	@echo "Dica: se falhar com BucketNotEmpty, execute 'make empty-bucket BUCKET=<nome>' antes."
	@if [ -d "$(DIR)" ]; then cd $(DIR) && terraform destroy -auto-approve $(TF_ARGS) && cd -; fi
	@if [ -d "$(DIR2)" ]; then cd $(DIR2) && terraform destroy -auto-approve $(TF_ARGS) && cd -; fi

fmt: ## Formata arquivos Terraform recursivamente
	@echo "Formatando arquivos Terraform recursivamente..."
	terraform fmt -recursive

validate: ## Valida sintaxe e configuração do módulo raiz e exemplos
	@echo "Validando configuração..."
	terraform validate
	@if [ -d "$(DIR)" ]; then cd $(DIR) && terraform validate && cd -; fi
	@if [ -d "$(DIR2)" ]; then cd $(DIR2) && terraform validate && cd -; fi

test: ## Executa suíte de testes automatizados do Terraform (mock_provider, 100% offline)
	@echo "Executando suíte de testes automatizados do Terraform..."
	terraform test

clean: ## Limpa arquivos de cache (.terraform), locks e estados locais
	@echo "Limpando arquivos de cache (.terraform), locks e estados..."
	find . -type d -name ".terraform" -prune -exec rm -rf {} +
	find . -type f -name ".terraform.lock.hcl" -delete
	find . -type f -name "*.tfstate" -delete
	find . -type f -name "*.tfstate.backup" -delete

pre-commit: ## Executa pre-commit hooks
	@echo "Executando pre-commit hooks..."
	pre-commit run --all-files

update-badges: ## Atualiza badges de versão em docs/.header.md a partir de version.tf
	@echo "Atualizando versões nos badges em docs/.header.md a partir de version.tf..."
	@python3 scripts/update-badges.py

docs: update-badges ## Gera documentação README.md no módulo raiz e nos exemplos com terraform-docs
	@echo "Gerando documentação com terraform-docs..."
	terraform-docs .
	@if [ -d "$(DIR)" ]; then cd $(DIR) && terraform-docs markdown table --output-file README.md . && cd -; fi
	@if [ -d "$(DIR2)" ]; then cd $(DIR2) && terraform-docs markdown table --output-file README.md . && cd -; fi
	@python3 -c 'import os; [open(p, "ab").write(b"\n") for p in ["README.md", "$(DIR)/README.md", "$(DIR2)/README.md"] if os.path.isfile(p) and not open(p, "rb").read().endswith(b"\n")]'
