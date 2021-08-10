# README

## Run App in Development

### Requirements

Make sure that the follwing requirements are installed on your system and postgres is running on port

* Ruby with RVM: -v 2.5.8

* Rails -v 5.2.3

* Postgres -v >= 10

### Genrate a master key for rail credentials

Copy the content of `credentials.example.yml` and paste it into the crendentials.yml.enc file. To do so run the following command:

```
EDITOR=vim rails credentials:edit
```

paste your content, then save and quit

```
:wq
```

Notice: If you find issues at this level tru to delete any crendentials.yml.enc or master.key file from the project

### Database creation

```
rake db:create
```

### Database migration and seedings

```
rake db:migrate
rake db:seed
```

### Seed Dummy examples data

```
rails db_examples:seed_dummy
```

### Run the App

* Start Rails

```
make rails
```

* Start DealyedJobs

```
make delayed_jobs
```

* How to run the test suite

```
RAILS_ENV=test rspec
```
or Use parallel test ( faster ) Create the other databases first with :
```
rake parallel:create
```
Then
```
RAILS_ENV=test rake parallel:spec
```
## Run App in Production (Not required for developers)

### Connect to Github Package Registry

```
 docker login docker.pkg.github.com -u USERNAME -p PASSWORD/TOKEN
```

### Build and Tag an Image

* For Production

```
 docker build -t docker.pkg.github.com/amine4videri/bivision/bivision:VERSION \
  -f docker/app/DockerFile \
  --build-arg RAILS_ENV=production \
  --build-arg RAKE_ENV=production \
  --build-arg WITHOUT_TEST="--without development test" \
  --no-cache .
```

* For Staging

```
  docker build \
    -t docker.pkg.github.com/amine4videri/bivision/bivision:VERSION-staging \
    -f docker/app/DockerFile \
    --build-arg RAILS_ENV=staging \
    --build-arg RAKE_ENV=staging \
    --no-cache .
```

### Push the image to GitHub Package Registry

```
docker push docker.pkg.github.com/amine4videri/bivision/bivision:VERSION
```

### Seed Dummy examples data
```
rails db_examples:seed_dummy
```
