require "rails_helper"

RSpec.describe "POST journey/spot/narrate", type: :request do
  it "narrates the given candidate" do
    allow(SpotterAdapters::NarratorAdapter).to receive(:call)
      .with(candidate: hash_including(kind: "ship", mmsi: "123456789"))
      .and_return("That's a harbour pilot boat.")

    post "/journey/spot/narrate", params: { candidate: { kind: "ship", mmsi: "123456789", distance_m: 500 } }

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq("summary" => "That's a harbour pilot boat.")
  end

  it "returns 503 when narration is unavailable" do
    allow(SpotterAdapters::NarratorAdapter).to receive(:call).and_return(nil)

    post "/journey/spot/narrate", params: { candidate: { kind: "ship" } }

    expect(response).to have_http_status(:service_unavailable)
  end

  it "returns 400 when candidate is missing" do
    post "/journey/spot/narrate", params: {}

    expect(response).to have_http_status(:bad_request)
  end
end
