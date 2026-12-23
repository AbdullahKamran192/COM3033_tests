import sys
import csv
import json

# example_test_user_inputs = {
#     "value": 500000,
#     "house_type": 'D',
#     "postcode": "GU1 5RF",
#     "county": "SURREY"
# }

with open("user_inputs_hadoop.json", "r") as file:
    provided_user_inputs = json.load(file) 

date_statistics = {}
similar_price_factor = 0.1
similar_price_house_high = (provided_user_inputs["house_value"] * similar_price_factor) + provided_user_inputs["house_value"]
similar_price_house_low = provided_user_inputs["house_value"] - (provided_user_inputs["house_value"] * similar_price_factor)
user_postcode_district = provided_user_inputs["postcode"].partition(" ")[0]


for fields in csv.reader(sys.stdin):
    id = fields[0]
    house_value = int(fields[1])
    date_sold = fields[2]
    postcode = fields[3]
    house_type = fields[4]
    old_new = fields[5]
    tenure_duration = fields[6]
    district = fields[12] # not used as their not specific like postcode_districts.
    county = fields[13]
    category = fields[14]


    postcode_district = postcode.partition(" ")[0]

    if date_sold not in date_statistics:
         date_statistics[date_sold] = {
              "national_revenue": 0,
              "national_quantity": 0,

              "county_revenue": 0,
              "county_quantity": 0,
              "county_house_type_quantity": 0,
              "county_similar_priced_quantity": 0,

              "postcode_revenue": 0,
              "postcode_quantity": 0,
              "postcode_house_type_quantity": 0,
              "postcode_similar_priced_quantity": 0
         }

    date_statistics[date_sold]["national_revenue"] += house_value
    date_statistics[date_sold]["national_quantity"] += 1


    if county == provided_user_inputs["county"]:
        date_statistics[date_sold]["county_revenue"] += house_value
        date_statistics[date_sold]["county_quantity"] += 1

        if house_type == provided_user_inputs["house_type"]:
            date_statistics[date_sold]["county_house_type_quantity"] += 1

        if house_value > similar_price_house_low and house_value < similar_price_house_high:
            date_statistics[date_sold]["county_similar_priced_quantity"] += 1


    if postcode_district == user_postcode_district:

        date_statistics[date_sold]["postcode_revenue"] += house_value
        date_statistics[date_sold]["postcode_quantity"] += 1

        if house_type == provided_user_inputs["house_type"]:
            date_statistics[date_sold]["postcode_house_type_quantity"] += 1

        if house_value > similar_price_house_low and house_value < similar_price_house_high:
            date_statistics[date_sold]["postcode_similar_priced_quantity"] += 1

    


print(f"date_statistics\t{json.dumps(date_statistics)}")


