# frozen_string_literal: true

class JourneyController < ApplicationController
  def start
  end

  # Page-tab destinations shown once a journey has started — all three share
  # the same header as the landing page above (JourneyHeaderComponent), with
  # a TabBarComponent underneath. Overview hosts the location/topic step,
  # narrative and next-topic chips; Call History and Queue are placeholders
  # for another developer to build out.
  def overview
  end

  def call_history
  end

  def queue
  end

  def locate
    location = IpGeolocationService.call(ip: request.remote_ip)
    if location
      render json: location
    else
      render json: { error: "unavailable" }, status: :service_unavailable
    end
  end

  def locality
    lat = params.require(:lat).to_f
    lng = params.require(:lng).to_f
    result = LocalityService.call(lat:, lng:)
    if result
      render json: { place: result[:place] }
    else
      render json: { error: "unavailable" }, status: :service_unavailable
    end
  rescue ActionController::ParameterMissing => e
    render json: { error: e.message }, status: :bad_request
  end

  def narrate
    lat                = params.require(:lat).to_f
    lng                = params.require(:lng).to_f
    place              = params[:place].presence
    topic              = params[:topic].presence
    previous_narrative = params[:previous_narrative].presence
    interests          = params[:interests].presence
    snippet            = ActiveModel::Type::Boolean.new.cast(params[:snippet]) || false
    result = NarrativeService.call(lat:, lng:, place:, topic:, previous_narrative:, interests:, snippet:)
    if result
      render json: result
    else
      render json: { error: "unavailable" }, status: :service_unavailable
    end
  rescue ActionController::ParameterMissing => e
    render json: { error: e.message }, status: :bad_request
  end

  # "What's that?" — finds nearby ships, aircraft or radio antennas of the
  # requested kind, independent of the ambient place narration above.
  # Candidates are returned unnarrated; narration is fetched on demand
  # (see #narrate_spot) only for the one the traveller chooses to hear.
  def spot
    lat  = params.require(:lat).to_f
    lng  = params.require(:lng).to_f
    kind = params.require(:kind)
    result = SpotterService.call(lat:, lng:, kind:)
    if result
      render json: { candidates: result }
    else
      render json: { error: "unavailable" }, status: :service_unavailable
    end
  rescue ActionController::ParameterMissing => e
    render json: { error: e.message }, status: :bad_request
  end

  # Narrates a single candidate previously returned by #spot, once the
  # traveller actually wants to hear it (kept separate so browsing the list
  # doesn't pay for an LLM call per candidate).
  def narrate_spot
    candidate = params.require(:candidate).permit!.to_h.deep_symbolize_keys
    summary = SpotterAdapters::NarratorAdapter.call(candidate:)
    if summary
      render json: { summary: }
    else
      render json: { error: "unavailable" }, status: :service_unavailable
    end
  rescue ActionController::ParameterMissing => e
    render json: { error: e.message }, status: :bad_request
  end
end
