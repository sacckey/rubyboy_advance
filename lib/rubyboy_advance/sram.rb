# frozen_string_literal: true

module RubyboyAdvance
  class Sram
    attr_reader :data

    def initialize
      @data = Array.new(0x10000, 0xFF)
    end

    def read(addr)
      @data[addr]
    end

    def write(addr, value)
      @data[addr] = value
    end
  end
end
