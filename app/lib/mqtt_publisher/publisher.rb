require 'mqtt'
require 'json'

# Create a new MQTT client instance
# client = MQTT::Client.connect('143.244.206.51', 8883, ssl: true)

# # Publish a message to the "otenergy" topic : uuid, :machine_id, :value, :name, :unit

# message = { "uuid": 'trial1', "machine_id": 1, "value": 280, "name": 'test3', "unit": 'C', "timestamp": Time.now.to_i }.to_json

# client.publish('dummy/ot_energy', message)

# # Disconnect the client
# client.disconnect
