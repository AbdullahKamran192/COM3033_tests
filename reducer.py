import sys
import json
import csv

from datetime import datetime, timedelta
#from datetime import date
from collections import OrderedDict
from dateutil.parser import parse
#import matplotlib.pyplot as plt

# example_test_user_inputs = {
#     "value": 500000,
#     "house_type": 'D',
#     "postcode": "GU1 5RF",
#     "county": "SURREY"
# }

with open("user_inputs_hadoop.json", "r") as file:
    provided_user_inputs = json.load(file) 

# dividea day by the year total, outputs a fraction which represents how much
# of the total year market is shared by this date
# factors include national revenue, county revenue, county quantity, etc.
def normalise_factor(factor_value, factor_total, factor_weight):
    if factor_total == 0:
        return 0
    else:
        # multiply with the factor_weight to take into consider how strong the user's
        # county/district is compared nationally.
        return (factor_value / factor_total) * factor_weight

dynamic_weights = None

# read weights.txt and load the dynamic weights created by the previous mapreduce job.
with open("weights.json", "r") as file:
    key, value = file.readline().strip().split("\t", 1)
    dynamic_weights = json.loads(value)


# combine all date_statistics from different mappers into one date_statistics.
# The reducer can handle multipler mappers, when the dataset grows.
date_statistics = {}

for line in sys.stdin: 
    key, value = line.strip().split("\t", 1)

    data = json.loads(value)

    for date, stats in data.items():

        if date not in date_statistics:
            date_statistics[date] = stats

        else:
            for factor, value in stats.items():
                date_statistics[date][factor] += value


user_county = provided_user_inputs["county"]
user_house_type = provided_user_inputs["house_type"]
user_postcode_district = provided_user_inputs["postcode"].partition(" ")[0] 

county_weights = dynamic_weights["county_weights"][user_county]
postcode_weights = dynamic_weights["postcode_weights"][user_postcode_district]


# normalise each data/factor inside of date_statistics. Which will represent the
# importance of each date compared to the year total. The value is also multiplied
# by the factor_weight to take into consideration the strength/importance of the user's
# county/postcode_district compared nationally. 

# To carry out the calculations all required corresponding values are passed to the
# normalise_factor() function and the output is stored in the normalised_date_statistics dictionary.

normalised_date_statistics = {}

for date, stats in date_statistics.items():

    normalised_date_statistics[date] = {
        "national_revenue": normalise_factor(
            stats["national_revenue"], 
            dynamic_weights["total_sold_revenue"], 
            dynamic_weights["national_weight"]),


        "national_quantity": normalise_factor(
            stats["national_quantity"],  
            dynamic_weights["total_sold_quantity"],
            dynamic_weights["national_weight"] 
        ),

        "county_quantity": normalise_factor(
            stats["county_quantity"],
            county_weights["local_total_sold_quantity"],
            county_weights["local_quantity_weight"]
        ),

        "county_revenue": normalise_factor(
            stats["county_revenue"],
            county_weights["local_total_sold_revenue"],   
            county_weights["local_revenue_weight"] 
        ),

        "county_similar_priced_quantity": normalise_factor(
            stats["county_similar_priced_quantity"],
            county_weights["local_similar_priced_houses"], 
            county_weights["local_similar_priced_houses_weight"] 
        ),

        "county_house_type_quantity": normalise_factor(
            stats["county_house_type_quantity"],
            county_weights["local_house_type_quantity"][user_house_type],
            county_weights["local_house_type_weight"][user_house_type]
        ),


        "postcode_revenue": normalise_factor(
            stats["postcode_revenue"],
            postcode_weights["local_total_sold_revenue"],
            postcode_weights["local_revenue_weight"]
        ),

        "postcode_quantity": normalise_factor(
            stats["postcode_quantity"],
            postcode_weights["local_total_sold_quantity"],
            postcode_weights["local_quantity_weight"]
        ),

        "postcode_house_type_quantity": normalise_factor(
            stats["postcode_house_type_quantity"],
            postcode_weights["local_house_type_quantity"][user_house_type],
            postcode_weights["local_house_type_weight"][user_house_type]
        ),

        "postcode_similar_priced_quantity": normalise_factor(
            stats["postcode_similar_priced_quantity"],
            postcode_weights["local_similar_priced_houses"],
            postcode_weights["local_similar_priced_houses_weight"]
        )
    }

# ============= Sum up the 7 days normalisations into 52 weeks ================

# convert the daily scores normalisation to weekly using isocalendar

normalised_week_statistics = {}

for date, date_stats in normalised_date_statistics.items():

    week_number = datetime.strptime(date, "%Y-%m-%d %H:%M").isocalendar()[1]

    if week_number not in normalised_week_statistics:
        normalised_week_statistics[week_number] = 0

    normalised_week_statistics[week_number] += sum(date_stats.values())


# sort the normalised_week_statistics by week

normalised_week_statistics = OrderedDict(sorted(normalised_week_statistics.items(), key=lambda item: item[0]))


# convert the decimal long scores into short real numbers easy for user to read and understand

for week, score in normalised_week_statistics.items():
    normalised_week_statistics[week] = round(score * 100, 2)



# Visualise the results

# weeks = list(normalised_week_statistics.keys())
# scores = list(normalised_week_statistics.values())


# plt.bar(weeks,scores)
# plt.show()




print(json.dumps(normalised_week_statistics))
