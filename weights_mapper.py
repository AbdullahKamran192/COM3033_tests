#!/usr/bin/env python3

import sys
import csv
import json

from datetime import datetime
from datetime import date
from collections import OrderedDict
from dateutil.parser import parse



similar_price_factor = 0.1 # 10 %

with open("user_inputs_hadoop.json", "r") as file:
    user_inputs = json.load(file)


provided_user_price_input = user_inputs["house_value"]



county_statistics = {}
postcode_district_statistics = {}
total_sold_quantity = 0
total_sold_revenue = 0



for fields in csv.reader(sys.stdin):
    id = fields[0]
    house_value = int(fields[1])
    date_sold = fields[2]
    postcode = fields[3]
    house_type = fields[4]
    old_new = fields[5]
    tenure_duration = fields[6]
    building_number = fields[7]   # not required. irrelevant
    unit_number = fields[8] # not required. irrelevant
    street = fields[9] # not required.
    locality = fields[10] # not used. redundant
    town = fields[11] # not used. redundant
    district = fields[12] # not used as their not specific like postcode_districts.
    county = fields[13]
    category = fields[14]
    record_changes = fields[15] # not required. irrelevant

    if fields[16]:
        total_county_properties = int(fields[16])
    else:
        total_county_properties = None

    total_sold_quantity += 1
    total_sold_revenue += house_value

    postcode_district = postcode.partition(" ")[0]

    if postcode_district not in postcode_district_statistics:
        postcode_district_statistics[postcode_district] = {
            "total_revenue": 0,
            "total_quantity": 0,
            "similar_priced_houses": 0,
            "house_types": {
                "D": 0,
                "S": 0,
                "T": 0,
                "F": 0,
                "O": 0
            }
        }

    postcode_district_statistics[postcode_district]["total_revenue"] += house_value
    postcode_district_statistics[postcode_district]["total_quantity"] += 1
    postcode_district_statistics[postcode_district]["house_types"][house_type] += 1


    if county not in county_statistics:
        county_statistics[county] = {
            "total_properties": total_county_properties,
            "total_revenue": 0,
            "total_quantity": 0,
            "similar_priced_houses": 0,
            "house_types": {
                "D": 0,
                "S": 0,
                "T": 0,
                "F": 0,
                "O": 0
            }
        }

    county_statistics[county]["total_revenue"] += house_value
    county_statistics[county]["total_quantity"] += 1
    county_statistics[county]["house_types"][house_type] += 1

    # similarly priced homes county add
    high = provided_user_price_input + (provided_user_price_input * similar_price_factor)
    low = provided_user_price_input - (provided_user_price_input * similar_price_factor)


    if house_value > low and house_value < high:
        county_statistics[county]["similar_priced_houses"] += 1
        postcode_district_statistics[postcode_district]["similar_priced_houses"] += 1




output = {
    "postcode_district_statistics": postcode_district_statistics,
    "county_statistics": county_statistics,
    "total_sold_quantity": total_sold_quantity,
    "total_sold_revenue": total_sold_revenue
}

#print(json.dumps(output, indent=4, sort_keys=True))

print(f"statistics\t{json.dumps(output)}")


"""
Expected output


statistics = {

    total_sold_quantity = 0,
    total_sold_revenue = 0,

    county_statistics = {
        "Surrey": {
            "total_revenue": ...,
            "total_quantity": ...,
            "house_types": {
                "D": ...,
                "S": ...,
                ...
            },
            "old_build_sold": ...,
            "new_build_sold": ...,
            ...
        }
        "Kent": {
            "total_revenue": ...,
            "total_quantity": ...,
            "house_types": {
                "D": ...,
                "S": ...,
                ...
            },
            "old_build_sold": ...,
            "new_build_sold": ...,
            ...
        }
    },

    "postcode_district_statistics": {
        "GU1": {
            "total_revenue": ...,
            "total_quantity": ...
        },
        "GU11": {
            "total_revenue": ...,
            "total_quantity": ...
        },
        "RG7": {
            "total_revenue": ...,
            "total_quantity": ...
        },
        ...
    }



}
...
"""
