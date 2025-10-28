platform :ios, '15.0'

target 'rijscholen' do
  # Firebase werkt prima als statische libraries; dynamic frameworks niet forceren
  use_frameworks! :linkage => :static

  # Kies de juiste subspecs; 'FirebaseCore' en 'FirebaseAuth' zijn hier niet nodig
  pod 'Firebase/Auth'
  pod 'Firebase/Firestore'
  pod 'FirebaseFirestoreSwift'
end

target 'rijscholenTests' do
  inherit! :search_paths
end

target 'rijscholenUITests' do
  inherit! :search_paths
end
