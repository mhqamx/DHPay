require 'xcodeproj'

project_path = File.join(__dir__, 'DHPaySDK.xcodeproj')
project = Xcodeproj::Project.open(project_path)

test_target = project.targets.find { |t| t.name == 'DHPaySDK_Tests' }
abort 'DHPaySDK_Tests target not found' unless test_target

# 找到/创建 Tests 组
tests_group = project.main_group.find_subpath('Tests', true)
tests_group.set_source_tree('SOURCE_ROOT') if tests_group.source_tree.nil?

# 已在 target 中的源文件名集合
existing = test_target.source_build_phase.files.map { |bf| bf.file_ref && bf.file_ref.path }.compact.map { |p| File.basename(p) }

Dir[File.join(__dir__, 'Tests', '*.m')].sort.each do |m|
  base = File.basename(m)
  next if existing.include?(base)

  ref = tests_group.files.find { |f| f.path && File.basename(f.path) == base }
  # Tests 组本身 path 已是 "Tests"，文件相对组只用 basename，避免出现 Tests/Tests/...
  ref ||= tests_group.new_file(base)
  test_target.add_file_references([ref])
  puts "added #{base}"
end

project.save
puts 'saved'
