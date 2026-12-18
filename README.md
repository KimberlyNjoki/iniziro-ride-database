# INIZIRO RIDE DATABASE PROJECT

## About My Project

For my database project, I decided to work on a ride-sharing system called Iniziro Ride. I wanted to create a database that would help manage passengers, drivers, vehicles, trips and payments.

I started by identifying the main entities and their relationships. I then drew my Entity Relationship Diagram (ERD) using Crow's Foot notation to show how the tables connect.

## Creating My Database

After finishing my ER diagram, I moved to MySQL Workbench, where I created my database and five tables:

- Passengers
- Drivers
- Vehicles
- Trips
- Payments

I added primary keys and foreign keys to connect the tables. I also included constraints such as NOT NULL, UNIQUE, CHECK and ENUM to help keep my data organised and valid.

## Adding Data and Writing Queries

I used CSV files to add sample records to my tables. After that, I started writing SQL queries to practise working with my data.

Some of the things I worked on included:

- SELECT to retrieve records.
- INSERT to add records.
- UPDATE to change records.
- DELETE to remove records.
- JOIN to combine information from different tables.
- COUNT, SUM and AVG to calculate and summarise data.

## Stored Procedures

I created two stored procedures.

1. GetDriverTripSummary: I used this to retrieve a driver's completed trips and calculate their total earnings.

2. GetPassengerTripHistory: I used this to retrieve all the trips belonging to a particular passenger.

I also used CALL statements to run and test both procedures.

## Triggers

I also worked on two triggers.

1. UpdateDriverStatusOnTripStart: This automatically changes a driver's status to busy when their trip starts.

2. PreventPaymentForCancelledTrip: This prevents a payment from being recorded for a cancelled trip.

## What I Learned

This project helped me understand how to plan and build a relational database from scratch. I got to practise creating tables, connecting them using keys, adding constraints and writing different SQL queries.

I also got to learn how stored procedures and triggers work and how they help automate database operations.

It was a good learning experience because I got to apply what I had been learning in class to an actual project.
