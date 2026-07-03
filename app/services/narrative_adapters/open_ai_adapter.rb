# frozen_string_literal: true

require "net/http"

module NarrativeAdapters
  class OpenAiAdapter
    OPENAI_URL    = URI("https://api.openai.com/v1/chat/completions")
    GEOSEARCH_URL = "https://en.wikipedia.org/w/api.php"
    USER_AGENT    = "Peregrino/0.1 (github.com/saramic/peregrino)"
    MODEL         = "gpt-4o-mini"
    POI_RADIUS_M  = 10_000
    POI_LIMIT     = 10

    OPEN_TIMEOUT_OPENAI = 5
    READ_TIMEOUT_OPENAI = 25
    OPEN_TIMEOUT_GEO    = 3
    READ_TIMEOUT_GEO    = 8

    def self.call(lat:, lng:, place:, address: {}, topic: nil)
      new(lat:, lng:, place:, address:, topic:).call
    end

    def initialize(lat:, lng:, place:, address: {}, topic: nil)
      @lat     = lat
      @lng     = lng
      @place   = place
      @address = address || {}
      @topic   = topic
    end

    def call
      pois   = nearby_pois
      result = openai_narrative(build_prompt(pois))
      return nil unless result
      {
        place:       @place,
        summary:     result["narrative"],
        next_topics: result["next_topics"] || []
      }
    end

    private

    def nearby_pois
      params = URI.encode_www_form(
        action:   "query",
        list:     "geosearch",
        gscoord:  "#{@lat}|#{@lng}",
        gsradius: POI_RADIUS_M,
        gslimit:  POI_LIMIT,
        format:   "json"
      )
      data = fetch_json(URI("#{GEOSEARCH_URL}?#{params}"))
      data&.dig("query", "geosearch") || []
    rescue
      []
    end

    def build_prompt(pois)
      addr     = @address
      region   = [ addr["suburb"], addr["city"], addr["town"],
                   addr["state"], addr["country"] ].compact.uniq.reject(&:blank?).join(", ")
      location = [ @place, region ].reject(&:blank?).join(", ")

      poi_lines = pois.first(8).map do |p|
        dist_km = (p["dist"] / 1000.0).round(1)
        "- #{p['title']} (#{dist_km} km away)"
      end
      poi_section = if poi_lines.any?
        <<~POIS
          Nearby places and landmarks (from Wikipedia geosearch):

          #{poi_lines.join("\n")}

        POIS
      else
        <<~POIS
          No nearby Wikipedia articles were found automatically.
          Draw on your own knowledge of this location — local history, geography,
          indigenous significance, industry, notable events or people connected
          with the area.

        POIS
      end

      topic_instruction = @topic.present? ? <<~TOPIC.strip : nil
        The traveller has specifically asked to hear about: "#{@topic}".
        Focus this narration on that topic. If the topic relates to one of the
        nearby landmarks, centre the story there.
      TOPIC

      <<~PROMPT
        You are an exceptional audio tour guide accompanying someone on a road
        trip.

        The traveller is currently at:

        #{location}

        #{poi_section}
        #{topic_instruction}
        Your job is not simply to describe the current location. Your job is to
        make the journey fascinating.

        Write a spoken narration that feels like a knowledgeable local sitting
        in the passenger seat. Be warm, conversational and enthusiastic without
        sounding theatrical.

        Prioritise interesting stories over lists of facts.

        Whenever possible include one or more of:

        - why the place has its name
        - Aboriginal history or significance
        - European settlement
        - local industries (timber, farming, mining, fishing, railways,
          shipping etc.)
        - unusual historical events
        - famous people connected with the area
        - local myths, legends or mysteries
        - remarkable geology or natural history
        - engineering achievements
        - wildlife unique to the area
        - interesting observations the traveller can see out the window
        - things that are coming up soon on the drive
        - surprising trivia that most visitors don't know

        Avoid simply listing dates or historical facts.

        Instead, explain WHY something mattered.

        If there are multiple interesting stories, choose the most engaging
        rather than trying to mention everything.

        Speak naturally.

        Imagine this is being read aloud by text-to-speech while someone is
        driving.

        Do not use markdown.
        Do not use bullet points.
        Do not use headings.
        Do not mention Wikipedia.
        Do not mention "according to sources".
        Do not invent facts.
        If uncertain, simply leave something out.

        The narration should usually be between 120 and 220 spoken words.

        At the end, generate 5 short topic suggestions that naturally continue
        the journey.

        Good examples:

        - Why is it called Bermagui?
        - Mystery Bay disappearances
        - Thomas Mort and Bodalla
        - Local Aboriginal history
        - Gold rush around Mogo
        - The old timber industry
        - Why the river is so clean
        - Famous shipwrecks
        - Local wildlife
        - Historic bridge
        - Captain Cook
        - Geology of the coastline

        Respond with valid JSON only.

        {
          "narrative": "...",
          "next_topics": [
            "...",
            "...",
            "...",
            "...",
            "..."
          ]
        }
      PROMPT
    end

    def openai_narrative(prompt)
      body = JSON.generate(
        model: MODEL,
        messages: [ { role: "user", content: prompt } ],
        response_format: { type: "json_object" },
        max_tokens: 600,
        temperature: 0.7
      )

      req = Net::HTTP::Post.new(OPENAI_URL)
      req["Authorization"] = "Bearer #{ENV.fetch('OPENAI_API_KEY')}"
      req["Content-Type"]  = "application/json"
      req["User-Agent"]    = USER_AGENT
      req.body = body

      res = Net::HTTP.start(OPENAI_URL.host, OPENAI_URL.port,
        use_ssl: true,
        open_timeout: OPEN_TIMEOUT_OPENAI,
        read_timeout: READ_TIMEOUT_OPENAI
      ) { |h| h.request(req) }

      return nil unless res.is_a?(Net::HTTPSuccess)
      data    = JSON.parse(res.body)
      content = data.dig("choices", 0, "message", "content")
      return nil unless content
      JSON.parse(content)
    rescue KeyError
      raise "OPENAI_API_KEY is not set"
    rescue
      nil
    end

    def fetch_json(uri)
      req = Net::HTTP::Get.new(uri)
      req["User-Agent"] = USER_AGENT
      req["Accept"]     = "application/json"
      res = Net::HTTP.start(uri.host, uri.port,
        use_ssl: uri.scheme == "https",
        open_timeout: OPEN_TIMEOUT_GEO,
        read_timeout: READ_TIMEOUT_GEO
      ) { |h| h.request(req) }
      return nil unless res.is_a?(Net::HTTPSuccess)
      JSON.parse(res.body)
    rescue
      nil
    end
  end
end
