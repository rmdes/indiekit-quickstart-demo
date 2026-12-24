# make install APP=<domain>  build, push and create the app (first time)
# make deploy APP=<domain>   build, push and update the app
# make theme                 take the latest quickstart (and its theme)
IMAGE := rmdes/indiekit-quickstart-demo
TAG   := $(shell git rev-parse --short HEAD)

.PHONY: build push install deploy theme
build:
	@test -z "$$(git status --porcelain)" || { echo "Commit first: the image is tagged with the commit."; exit 1; }
	git submodule update --init --recursive
	docker build -t $(IMAGE):$(TAG) .

push: build
	docker push $(IMAGE):$(TAG)

install: push
	@test -n "$(APP)" || { echo "APP=<domain> is required"; exit 1; }
	cloudron install --location $(APP) --image $(IMAGE):$(TAG)

deploy: push
	@test -n "$(APP)" || { echo "APP=<domain> is required"; exit 1; }
	cloudron update --app $(APP) --image $(IMAGE):$(TAG) --no-backup

theme:
	git submodule update --remote quickstart
	git -C quickstart submodule update --init
	git submodule status --recursive
