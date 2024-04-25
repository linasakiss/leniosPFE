# README

## Run App in Development

### Requirements

Make sure that the follwing requirements are installed on your system and postgres is running on port

* Ruby with RVM: -v 2.7.6

* Rails -v 6.1.7

* Postgres -v >= 10

### Generate a master key for rail credentials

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
bin/dev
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

### Seed Dummy examples data
```
rails db_examples:seed_dummy
```
