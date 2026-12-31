// THE NIGHTS' OWN TREE. Owner: nights. The creatures' made body (assets/people/walking_tree) carries only painted corners: beside the photographed birches the tree was the one brown thing in the wood, and gave itself away.
// So on its own night it wears the body with photographed birch bark: night_tree (creature_walking_tree.mjs), a name BeastRig does not know. (The troll was tried the same way: his made body has the better face, so he keeps it.)
import tree from './creature_walking_tree.mjs';
export default k=>tree({...k,model:(n,o)=>k.model('night_tree',{...o,pack:'night'})})
