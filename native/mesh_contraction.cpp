// Mean curvature flow for MAGIN. All exported indices start at one.
// Process each closed component separately, retaining the original row IDs.
#include <CGAL/Exact_predicates_inexact_constructions_kernel.h>
#include <CGAL/Surface_mesh.h>
#include <CGAL/Mean_curvature_flow_skeletonization.h>
#include <CGAL/boost/graph/IO/polygon_mesh_io.h>
#include <CGAL/boost/graph/helpers.h>
#include <CGAL/Polygon_mesh_processing/connected_components.h>
#include <CGAL/Polygon_mesh_processing/self_intersections.h>

#include <array>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>

using Kernel = CGAL::Exact_predicates_inexact_constructions_kernel;
using Mesh = CGAL::Surface_mesh<Kernel::Point_3>;
using Skeletonization = CGAL::Mean_curvature_flow_skeletonization<Mesh>;
using Skeleton = Skeletonization::Skeleton;
namespace PMP = CGAL::Polygon_mesh_processing;

struct Component {
    Mesh mesh;
    std::vector<std::size_t> original;
};

static std::vector<Component> split(Mesh& mesh)
{
    auto label = mesh.add_property_map<Mesh::Face_index, std::size_t>("f:component", 0).first;
    std::vector<Component> parts(PMP::connected_components(mesh, label));
    std::vector<Mesh::Vertex_index> local(mesh.number_of_vertices(), Mesh::null_vertex());
    std::vector<std::size_t> owner(local.size(), parts.size());
    for (auto f : mesh.faces()) {
        const auto id = label[f];
        auto& part = parts[id];
        std::array<Mesh::Vertex_index, 3> triangle;
        std::size_t j = 0;
        for (auto v : CGAL::vertices_around_face(mesh.halfedge(f), mesh)) {
            if (local[v] == Mesh::null_vertex()) {
                owner[v] = id;
                local[v] = part.mesh.add_vertex(mesh.point(v));
                part.original.push_back(v.idx());
            }
            if (owner[v] != id)
                throw std::runtime_error("Components share a non-manifold vertex.");
            triangle[j++] = local[v];
        }
        if (part.mesh.add_face(triangle[0], triangle[1], triangle[2]) == Mesh::null_face())
            throw std::runtime_error("Cannot reconstruct a connected component.");
    }
    return parts;
}

int main(int argc, char* argv[])
try {
    if (argc != 3) {
        std::cerr << "Usage: magin_skeleton input.off output_prefix\n"
                     "       magin_skeleton --check input.off\n";
        return 1;
    }

    const bool check = std::string(argv[1]) == "--check";
    Mesh mesh;
    if (!CGAL::IO::read_polygon_mesh(argv[check ? 2 : 1], mesh) || mesh.is_empty()
        || !CGAL::is_triangle_mesh(mesh) || !CGAL::is_closed(mesh)
        || !CGAL::is_valid_polygon_mesh(mesh))
        throw std::runtime_error("A closed triangular mesh is required.");
    if (PMP::does_self_intersect(mesh)) {
        std::cerr << "Surface has self-intersections.\n";
        return 2;
    }
    if (check) return 0;

    const std::string prefix = argv[2];
    std::ofstream nodes(prefix + "_vertices.csv");
    std::ofstream links(prefix + "_edges.csv");
    std::ofstream ids(prefix + "_map.csv");
    for (auto stream : {&nodes, &links, &ids})
        stream->exceptions(std::ios::badbit | std::ios::failbit);

    nodes << std::setprecision(17) << "skeleton_vertex_id,x,y,z,component_id\n";
    links << "source_id,target_id,component_id\n";
    ids << "mesh_vertex_id,skeleton_vertex_id,component_id\n";
    std::size_t offset = 1;
    auto parts = split(mesh);
    for (std::size_t i = 0; i < parts.size(); ++i) {
        auto& part = parts[i];
        Skeleton skeleton;
        Skeletonization mcs(part.mesh);
        mcs.set_quality_speed_tradeoff(0.5);
        mcs.set_medially_centered_speed_tradeoff(0.5);
        mcs.contract_until_convergence();
        mcs.convert_to_skeleton(skeleton);

        for (auto v : CGAL::make_range(vertices(skeleton))) {
            const auto& p = skeleton[v].point;
            nodes << offset + v << ',' << p.x() << ',' << p.y() << ',' << p.z()
                  << ',' << i + 1 << '\n';
            for (auto row : skeleton[v].vertices)
                ids << part.original.at(row.idx()) + 1 << ',' << offset + v
                    << ',' << i + 1 << '\n';
        }
        for (auto e : CGAL::make_range(edges(skeleton)))
            links << offset + source(e, skeleton) << ',' << offset + target(e, skeleton)
                  << ',' << i + 1 << '\n';
        offset += num_vertices(skeleton);
    }
    nodes.close();
    links.close();
    ids.close();
    return 0;
}
catch (const std::exception& err) {
    std::cerr << err.what() << '\n';
    return 1;
}
