# frozen_string_literal: true

module PixCharges
  # Monta um campo EMV no formato ID + tamanho + valor
  module EmvField
    def self.build(id, value)
      length = value.length.to_s.rjust(2, "0")
      "#{id}#{length}#{value}"
    end
  end
end
