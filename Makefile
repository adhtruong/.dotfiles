help: ## Display this help message
	@echo "Available targets:"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
	sort | \
	awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-20s\033[0m %s\n", $$1, $$2}'

.PHONY: all
all: install-bundle link ## Install all dependencies and link dotfiles

.PHONY: link
link: ## Link all dotfiles to home directory using GNU Stow
	stow --verbose --target=$$HOME -R */

.PHONY: delete
delete: ## Remove all dotfile links from home directory
	stow --verbose --target=$$HOME --delete */

.PHONY: brewfile
brewfile: ## Update Brewfile with currently installed packages
	brew bundle dump --force
	# filter out comments and untracked package managers (go, cargo, uv, npm)
	grep -vE '^#|^(go|cargo|uv|npm) ' Brewfile > Brewfile.tmp && mv Brewfile.tmp Brewfile

.PHONY: install-bundle
install-bundle: ## Install packages from Brewfile
	brew bundle --no-upgrade

.PHONY: karabiner
karabiner: ## Build Karabiner Elements configuration
	@cd karabiner/karabiner-config && npm ci && npm run build

.PHONY: lint
lint:  ## Run pre-commit hooks on all files
	prek run -a

.PHONY: prefs
prefs: ## Apply pinned macOS defaults settings
	@./preferences/manage-pinned.py apply

.PHONY: verify-prefs
verify-prefs: ## Check pinned macOS defaults settings match the live state
	@./preferences/manage-pinned.py verify
