//
//  SCNVector3+Extensions.swift
//  AR4D Measure
//

import SceneKit

extension SCNVector3 {

    func distance(to v: SCNVector3) -> Float {
        let d = self - v
        return sqrt(d.x*d.x + d.y*d.y + d.z*d.z)
    }

    func midpoint(to v: SCNVector3) -> SCNVector3 {
        SCNVector3((x+v.x)/2, (y+v.y)/2, (z+v.z)/2)
    }

    static func - (l: SCNVector3, r: SCNVector3) -> SCNVector3 { SCNVector3(l.x-r.x, l.y-r.y, l.z-r.z) }
    static func + (l: SCNVector3, r: SCNVector3) -> SCNVector3 { SCNVector3(l.x+r.x, l.y+r.y, l.z+r.z) }

    var length: Float { sqrt(x*x + y*y + z*z) }

    var normalized: SCNVector3 {
        let len = length
        guard len > 0 else { return SCNVector3(0,1,0) }
        return SCNVector3(x/len, y/len, z/len)
    }

    func cross(_ v: SCNVector3) -> SCNVector3 {
        SCNVector3(y*v.z - z*v.y, z*v.x - x*v.z, x*v.y - y*v.x)
    }

    func dot(_ v: SCNVector3) -> Float { x*v.x + y*v.y + z*v.z }
}
