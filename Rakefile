require "minitest/test_task"

# Runs every test/**/*_test.rb, with lib/ and test/ in the load path.
Minitest::TestTask.create(:test) do |task|
  task.test_globs = [ "test/**/*_test.rb" ]
end

task default: :test
