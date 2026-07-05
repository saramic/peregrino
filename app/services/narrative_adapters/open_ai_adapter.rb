# frozen_string_literal: true

require "net/http"

module NarrativeAdapters
  class OpenAiAdapter
    OPENAI_URL        = URI("https://api.openai.com/v1/chat/completions")
    GEOSEARCH_URL     = "https://en.wikipedia.org/w/api.php"
    OVERPASS_URL      = URI("https://overpass-api.de/api/interpreter")
    USER_AGENT        = "Peregrino/0.1 (github.com/saramic/peregrino)"
    MODEL             = "gpt-4o-mini"
    WIKI_RADIUS_M     = 10_000
    WIKI_LIMIT        = 10
    OVERPASS_RADIUS_M = 1_500

    OPEN_TIMEOUT_OPENAI = 5
    READ_TIMEOUT_OPENAI = 25
    OPEN_TIMEOUT_GEO    = 3
    READ_TIMEOUT_GEO    = 8

    INTEREST_FRAGMENTS = {
      "N" => "geology, the natural landscape, wildlife, and the environment",
      "G" => "engineering feats, infrastructure, and how things are built",
      "I" => "science, natural phenomena, archaeology, and the mysteries of how things came to be",
      "A" => "art, architecture, design, and creative expression",
      "S" => "community and cultural history, Aboriginal and indigenous history, and the people who shaped this place",
      "T" => "the overlooked contributions of women and minority communities, quirky local characters, geek and hobbyist culture, and the area's more colourful, rebellious side",
      "E" => "industry, trade, exploration, and the ambitious figures who built things here",
      "C" => "museums, archives, and how history gets preserved, catalogued, and passed down"
    }.freeze

    def self.call(lat:, lng:, place:, address: {}, topic: nil, previous_narrative: nil, interests: nil, snippet: false)
      new(lat:, lng:, place:, address:, topic:, previous_narrative:, interests:, snippet:).call
    end

    def initialize(lat:, lng:, place:, address: {}, topic: nil, previous_narrative: nil, interests: nil, snippet: false)
      @lat                = lat
      @lng                = lng
      @place              = place
      @address            = address || {}
      @topic              = topic
      @previous_narrative = previous_narrative
      @interests          = interests
      @snippet            = snippet
    end

    def call
      wiki_pois, osm_pois, llm_pois = fetch_pois
      result = openai_narrative(build_prompt(wiki_pois, osm_pois, llm_pois))
      return nil unless result
      {
        place:       @place,
        summary:     result["narrative"],
        next_topics: result["next_topics"] || []
      }
    end

    private

    def fetch_pois
      # Skip POI lookups when continuing a topic — we haven't moved and the
      # previous narrative already carries the location context.
      return [ [], [], [] ] if @previous_narrative.present?

      wiki_thread     = Thread.new { nearby_wiki_pois }
      overpass_thread = Thread.new { nearby_osm_pois }
      llm_thread      = Thread.new { discover_pois_via_llm }
      wiki_pois       = wiki_thread.value
      osm_pois        = overpass_thread.value
      llm_pois        = llm_thread.value

      Rails.logger.debug { "[OpenAiAdapter] wiki_pois: #{wiki_pois.map { |p| p['title'] }.inspect}" }
      Rails.logger.debug { "[OpenAiAdapter] osm_pois:  #{osm_pois.map { |p| p[:name] }.inspect}" }
      Rails.logger.debug { "[OpenAiAdapter] llm_pois:  #{llm_pois.inspect}" }

      [ wiki_pois, osm_pois, llm_pois ]
    end

    def nearby_wiki_pois
      params = URI.encode_www_form(
        action:   "query",
        list:     "geosearch",
        gscoord:  "#{@lat}|#{@lng}",
        gsradius: WIKI_RADIUS_M,
        gslimit:  WIKI_LIMIT,
        format:   "json"
      )
      data = fetch_json(URI("#{GEOSEARCH_URL}?#{params}"))
      data&.dig("query", "geosearch") || []
    rescue
      []
    end

    def nearby_osm_pois
      query = <<~OVERPASS
        [out:json][timeout:7];
        (
          node(around:#{OVERPASS_RADIUS_M},#{@lat},#{@lng})[tourism~"attraction|museum|viewpoint|artwork|gallery|memorial"];
          node(around:#{OVERPASS_RADIUS_M},#{@lat},#{@lng})[historic];
          node(around:#{OVERPASS_RADIUS_M},#{@lat},#{@lng})[natural~"peak|cave_entrance|waterfall|spring|beach|cliff"];
          node(around:#{OVERPASS_RADIUS_M},#{@lat},#{@lng})[leisure~"park|garden|nature_reserve"];
          way(around:#{OVERPASS_RADIUS_M},#{@lat},#{@lng})[tourism~"attraction|museum|viewpoint|gallery|memorial"];
          way(around:#{OVERPASS_RADIUS_M},#{@lat},#{@lng})[historic];
          way(around:#{OVERPASS_RADIUS_M},#{@lat},#{@lng})[leisure~"park|garden|nature_reserve"];
        );
        out center tags 20;
      OVERPASS

      req = Net::HTTP::Post.new(OVERPASS_URL)
      req["User-Agent"]   = USER_AGENT
      req["Content-Type"] = "application/x-www-form-urlencoded"
      req.body = URI.encode_www_form(data: query)

      res = Net::HTTP.start(OVERPASS_URL.host, OVERPASS_URL.port,
        use_ssl: true,
        open_timeout: OPEN_TIMEOUT_GEO,
        read_timeout: READ_TIMEOUT_GEO
      ) { |h| h.request(req) }

      return [] unless res.is_a?(Net::HTTPSuccess)

      (JSON.parse(res.body)["elements"] || []).filter_map do |el|
        tags = el["tags"] || {}
        name = tags["name"] || tags["name:en"]
        next unless name.present?
        type_key = %w[tourism historic natural leisure].find { |k| tags[k] }
        { name:, type: type_key ? tags[type_key] : nil }
      end.uniq { |p| p[:name] }.first(15)
    rescue
      []
    end

    def discover_pois_via_llm
      addr     = @address
      region   = [ addr["suburb"], addr["city"], addr["town"],
                   addr["state"], addr["country"] ].compact.uniq.reject(&:blank?).join(", ")
      location = [ @place, region ].reject(&:blank?).join(", ")

      prompt = <<~PROMPT
        List up to 10 specific points of interest within approximately 2 kilometres
        of coordinates #{@lat}, #{@lng} (#{location}).

        Include named landmarks, historic buildings, notable streets, parks,
        monuments, galleries, museums, or natural features you know about.

        Be specific — name actual places, not generic descriptions.
        If uncertain about a specific place, omit it.

        Respond with JSON only:
        {"pois": ["place name 1", "place name 2", ...]}
      PROMPT

      body = JSON.generate(
        model: MODEL,
        messages: [ { role: "user", content: prompt } ],
        response_format: { type: "json_object" },
        max_tokens: 200,
        temperature: 0.3
      )

      req = Net::HTTP::Post.new(OPENAI_URL)
      req["Authorization"] = "Bearer #{ENV.fetch('OPENAI_API_KEY')}"
      req["Content-Type"]  = "application/json"
      req["User-Agent"]    = USER_AGENT
      req.body = body

      res = Net::HTTP.start(OPENAI_URL.host, OPENAI_URL.port,
        use_ssl: true,
        open_timeout: OPEN_TIMEOUT_OPENAI,
        read_timeout: 10
      ) { |h| h.request(req) }

      return [] unless res.is_a?(Net::HTTPSuccess)
      content = JSON.parse(res.body).dig("choices", 0, "message", "content")
      return [] unless content
      JSON.parse(content)["pois"] || []
    rescue
      []
    end

    def build_prompt(wiki_pois, osm_pois, llm_pois = [])
      addr     = @address
      region   = [ addr["suburb"], addr["city"], addr["town"],
                   addr["state"], addr["country"] ].compact.uniq.reject(&:blank?).join(", ")
      location = [ @place, region ].reject(&:blank?).join(", ")

      wiki_lines = wiki_pois.map do |p|
        dist_km = (p["dist"] / 1000.0).round(1)
        "- #{p['title']} (#{dist_km} km)"
      end

      osm_lines = osm_pois.map do |p|
        p[:type] ? "- #{p[:name]} (#{p[:type]})" : "- #{p[:name]}"
      end

      llm_lines = llm_pois.map { |name| "- #{name}" }

      poi_section = if wiki_lines.any? || osm_lines.any? || llm_lines.any?
        parts = []
        parts << "Named landmarks nearby:\n#{wiki_lines.join("\n")}" if wiki_lines.any?
        parts << "Points of interest within #{OVERPASS_RADIUS_M}m:\n#{osm_lines.join("\n")}" if osm_lines.any?
        parts << "Known places of interest:\n#{llm_lines.join("\n")}" if llm_lines.any?
        parts.join("\n\n")
      else
        "Draw on your own knowledge of this location — history, geography, " \
        "indigenous significance, industry, notable events or people."
      end

      topic_instruction = if @topic.present? && @previous_narrative.present?
        <<~TOPIC.strip
          You have just told the traveller:

          "#{@previous_narrative}"

          They have now asked to hear more about: "#{@topic}".
          Continue naturally from where you left off. Reference the previous
          story only if it connects to this topic. Take the narrative further —
          do not repeat what was already said.
        TOPIC
      elsif @topic.present?
        <<~TOPIC.strip
          The traveller has asked to hear about: "#{@topic}".
          Focus this narration on that topic. If it relates to a nearby
          landmark, centre the story there.
        TOPIC
      end

      interest_fragments = @interests.to_s.chars.uniq.first(3).filter_map { |c| INTEREST_FRAGMENTS[c] }

      profile_instruction = if interest_fragments.any?
        <<~PROFILE.strip
          The traveller has told you they're especially interested in:
          #{interest_fragments.join('; ')}.

          Where a genuine connection exists between this location and any of
          these interests, lead with it. Never invent a connection that isn't
          real — if nothing here truly relates, just tell the best story you
          have.

          For the next_topics: every topic must have a genuine connection to
          one of these interests. Do not include a topic just because it's a
          well-known local landmark if it has nothing to do with what the
          traveller cares about. If fewer than 5 topics genuinely connect,
          return fewer than 5 rather than padding the list with unrelated ones.
        PROFILE
      end

      <<~PROMPT
        You are an exceptional audio tour guide accompanying someone as they
        travel through this area — on foot, by bike, by train, or by car.

        The traveller is currently at:

        #{location}

        #{poi_section}

        #{topic_instruction}
        #{profile_instruction}
        Your job is not simply to describe the current location. Your job is to
        make the journey fascinating.

        Write a spoken narration that feels like a knowledgeable local
        travelling companion. Be warm, conversational and enthusiastic without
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
        - interesting things visible right where the traveller is now
        - things that are coming up soon along the way
        - surprising trivia that most visitors don't know

        Avoid simply listing dates or historical facts.

        Instead, explain WHY something mattered.

        If there are multiple interesting stories, choose the most engaging
        rather than trying to mention everything.

        Speak naturally.

        Imagine this is being read aloud by text-to-speech while someone is
        travelling hands-free and can't look at a screen — whether they're
        walking, cycling, on a train, or driving.

        Do not use markdown.
        Do not use bullet points.
        Do not use headings.
        Do not mention Wikipedia or OpenStreetMap.
        Do not mention "according to sources".
        Do not invent facts.
        If uncertain, simply leave something out.

        #{length_instruction}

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

    def length_instruction
      if @snippet
        "Keep this to a tight snippet — around 50 spoken words, no more than 60. " \
        "Get straight to the single most interesting thing, no throat-clearing."
      else
        "The narration should usually be between 120 and 220 spoken words."
      end
    end

    def openai_narrative(prompt)
      body = JSON.generate(
        model: MODEL,
        messages: [ { role: "user", content: prompt } ],
        response_format: { type: "json_object" },
        max_tokens: @snippet ? 250 : 600,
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

      unless res.is_a?(Net::HTTPSuccess)
        Rails.logger.error { "[OpenAiAdapter] HTTP #{res.code}: #{res.body.truncate(200)}" }
        return nil
      end
      data    = JSON.parse(res.body)
      content = data.dig("choices", 0, "message", "content")
      return nil unless content
      JSON.parse(content)
    rescue KeyError
      Rails.logger.error { "[OpenAiAdapter] OPENAI_API_KEY is not set" }
      raise "OPENAI_API_KEY is not set"
    rescue => e
      Rails.logger.error { "[OpenAiAdapter] #{e.class}: #{e.message}" }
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
      unless res.is_a?(Net::HTTPSuccess)
        Rails.logger.error { "[OpenAiAdapter] HTTP #{res.code}: #{res.body.truncate(200)}" }
        return nil
      end
      data    = JSON.parse(res.body)
      content = data.dig("choices", 0, "message", "content")
      return nil unless content
      JSON.parse(content)
    rescue KeyError
      Rails.logger.error { "[OpenAiAdapter] OPENAI_API_KEY is not set" }
      raise "OPENAI_API_KEY is not set"
    rescue => e
      Rails.logger.error { "[OpenAiAdapter] #{e.class}: #{e.message}" }
    end
  end
end
