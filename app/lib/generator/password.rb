module Generator
  class Password
    CHARS = ('0'..'9').to_a + ('A'..'Z').to_a + ('a'..'z').to_a

    def self.random(length = 8)
      CHARS.sort_by { rand }.join[0...length]
    end
  end
end
