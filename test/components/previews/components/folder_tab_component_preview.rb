class Components::FolderTabComponentPreview < Lookbook::Preview
  layout "component_preview"

  # First tab, top of the right edge, brand gold, resting state
  def default
    render FolderTabComponent.new(index: 0, label: "Interests", color: "var(--color-brand)") do |c|
      c.with_icon do
        %(<svg viewBox="0 0 20 20" fill="none" stroke="currentColor" stroke-width="1.4">
            <circle cx="10" cy="10" r="7"/>
            <circle cx="10" cy="10" r="3.5"/>
            <circle cx="10" cy="10" r="0.75" fill="currentColor" stroke="none"/>
          </svg>).html_safe
      end
    end
  end

  # Second tab, stacked below the first — confirms tabs line up by index
  def second_tab
    render FolderTabComponent.new(index: 1, label: "Location", color: "#B36754") do |c|
      c.with_icon do
        %(<svg viewBox="0 0 20 20" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linejoin="round">
            <path d="M10 2.5c-3 0-5.5 2.3-5.5 5.5 0 4 5.5 9.5 5.5 9.5s5.5-5.5 5.5-9.5c0-3.2-2.5-5.5-5.5-5.5z"/>
            <circle cx="10" cy="8" r="2"/>
          </svg>).html_safe
      end
    end
  end

  # Active state — shrunk and brightened, as when its shelf is open
  def active
    render FolderTabComponent.new(index: 0, label: "Interests", color: "var(--color-brand)", data: { active: "true" }) do |c|
      c.with_icon do
        %(<svg viewBox="0 0 20 20" fill="none" stroke="currentColor" stroke-width="1.4">
            <circle cx="10" cy="10" r="7"/>
            <circle cx="10" cy="10" r="3.5"/>
            <circle cx="10" cy="10" r="0.75" fill="currentColor" stroke="none"/>
          </svg>).html_safe
      end
    end
  end

  # No icon — label only
  def label_only
    render FolderTabComponent.new(index: 0, label: "Plain", color: "var(--color-muted)")
  end
end
